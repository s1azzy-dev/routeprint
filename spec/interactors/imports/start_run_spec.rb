require "rails_helper"

RSpec.describe Imports::StartRun, type: :interactor do
  subject(:result) { described_class.call(input:) }

  let!(:source) { create(:imports_source) }
  let(:input) do
    {
      source_key: source.key,
      mode: "full",
      params: { "source_url" => "https://example.test/airports.csv", "parser_version" => "1" },
      items: [ { item_kind: "file", item_key: "all", params: { "source_url" => "https://example.test/airports.csv" } } ]
    }
  end

  around do |example|
    previous_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :solid_queue
    example.run
  ensure
    ActiveJob::Base.queue_adapter = previous_adapter
  end

  it "creates a durable run and queues item work with only the item id" do
    expect { result }.to change(SolidQueue::Job, :count).by(1)
    expect(result).to be_success

    run = source.runs.reload.sole
    expect(result.value!.fetch(:run)).to eq(run)
    item = run.items.sole
    expect_run(run)
    expect(item).to have_attributes(item_kind: "file", item_key: "all", status: "queued")
    expect_ready_job(item)
  end

  it "rejects empty runs before reserving a source" do
    input[:items] = []
    expect(result).to be_failure
    expect(source.runs).to be_empty
  end

  it "defers finalization when the queue refuses delivery" do
    allow(ActiveJob::Base.queue_adapter).to receive(:enqueue).and_raise(ActiveJob::EnqueueError)

    expect(result).to be_failure
    expect(result.failure[:code]).to eq(:enqueue_failed)
    expect(source.runs.sole).to be_status_queued
    Imports::FinalizeRunsJob.perform_now
    expect(source.runs.sole).to have_attributes(status: "failed", failed_item_count: 1)
    expect(source.runs.sole.items.sole.error_code).to eq("enqueue_failed")
  end

  it "keeps dispatched work and fails only undispatched items after partial dispatch" do
    input[:items] += %w[second third].map { |key| { item_kind: "file", item_key: key } }
    allow(ActiveJob::Base.queue_adapter).to receive(:enqueue).and_wrap_original do |enqueue, job|
      raise ActiveJob::EnqueueError if SolidQueue::Job.exists?(class_name: Imports::RunItemJob.name)

      enqueue.call(job)
    end

    expect(result).to be_failure
    items = source.runs.sole.items
    expect(items.pluck(:item_key, :status).to_h).to eq("all" => "queued", "second" => "failed", "third" => "failed")
    expect_ready_job(items.find_by!(item_key: "all"))
  end

  it "rejects a second active run for the same source" do
    described_class.call(input:)

    expect { result }.not_to change(SolidQueue::Job, :count)
    expect(result).to be_failure
    expect(result.failure[:code]).to eq(:run_already_active)
    expect(Imports::Run.count).to eq(1)
  end

  private

  def expect_run(run)
    expect(run).to have_attributes(
      source:,
      mode: "full",
      status: "queued",
      total_item_count: 1,
      params: include("parser_version" => "1")
    )
  end

  def expect_ready_job(item)
    job = SolidQueue::Job.where(class_name: Imports::RunItemJob.name).sole
    expect(job.queue_name).to eq("imports")
    expect(job.arguments.fetch("arguments")).to eq([ item.id ])
    expect(job.ready_execution).to be_present
  end
end

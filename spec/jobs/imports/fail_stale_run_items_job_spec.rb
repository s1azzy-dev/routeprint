require "rails_helper"

RSpec.describe Imports::FailStaleRunItemsJob do
  let(:run) { create(:imports_run, status: "running") }
  let!(:running) { create(:imports_run_item, run:, status: "running", started_at: 3.hours.ago) }
  let!(:queued) { create(:imports_run_item, run:, item_key: "queued", created_at: 3.hours.ago) }

  it "expires only unclaimed items and leaves aggregation to the other job" do
    claim = claim_job(running)
    described_class.perform_now
    expect(running.reload).to be_status_running
    expect(queued.reload).to have_attributes(status: "failed", error_code: "abandoned")

    SolidQueue::ClaimedExecution.where(id: claim.id).fail_all_with(StandardError.new("worker stopped"))
    described_class.perform_now
    expect(running.reload.error_code).to eq("abandoned")
    expect(run.reload).to be_status_running
    expect { described_class.perform_now }.not_to change { running.reload.finished_at }
  end

  it "uses each item's own deadline" do
    running.update!(created_at: 4.hours.ago, started_at: 1.minute.ago)
    queued.update!(created_at: 1.minute.ago)
    described_class.perform_now
    expect(running.reload).to be_status_running
    expect(queued.reload).to be_status_queued
  end

  it "preserves work and surfaces queue outages" do
    allow(SolidQueue::Job).to receive(:joins).and_raise(ActiveRecord::ConnectionNotEstablished)
    expect { described_class.perform_now }.to raise_error(ActiveRecord::ConnectionNotEstablished)
    expect(running.reload).to be_status_running
    expect(queued.reload).to be_status_queued
  end

  private

  def claim_job(item)
    job = Imports::RunItemJob.new(item.id)
    job.queue_name = "imports-#{item.id}"
    ActiveJob::QueueAdapters::SolidQueueAdapter.new.enqueue(job)
    worker = SolidQueue::Process.register(kind: "Worker", pid: Process.pid, name: SecureRandom.uuid)
    SolidQueue::ReadyExecution.claim([ job.queue_name ], 1, worker.id).sole
  end
end

require "rails_helper"

RSpec.describe Imports::RetryRun, type: :interactor do
  subject(:result) { described_class.call(input: { run_id: run.id }) }

  include_context "with Solid Queue"

  let!(:source) { create(:imports_source) }
  let!(:run) { create(:imports_run, source:, status: "partially_failed", mode: "full", params: { "parser_version" => "1" }, finished_at: 1.hour.ago) }
  let!(:failed_item) { create(:imports_run_item, run:, item_key: "failed", status: "failed", params: { "row_range" => [ 1, 10 ] }) }
  let!(:succeeded_item) { create(:imports_run_item, run:, item_key: "succeeded", status: "succeeded") }

  it "defers finishing the successor on a queue database error without changing the original" do
    allow(ActiveJob::Base.queue_adapter).to receive(:enqueue).and_raise(SolidQueue::Job::EnqueueError)

    expect(result).to be_failure
    expect(result.failure[:code]).to eq(:enqueue_failed)
    expect(run.retry_runs.sole).to be_status_queued
    Imports::FinalizeRunsJob.perform_now
    expect(run.retry_runs.sole).to have_attributes(status: "failed", failed_item_count: 1)
    expect(run.reload.status).to eq("partially_failed")
  end

  it "creates an auditable successor containing only failed work" do
    expect(result).to be_success

    retry_run = run.retry_runs.sole
    expect(retry_run).to have_attributes(retry_of_run: run, mode: "retry", status: "queued", params: run.params)
    item = retry_run.items.sole
    expect(item).to have_attributes(item_kind: "file", item_key: "failed", status: "queued", params: failed_item.params)
    expect(run.reload).to have_attributes(status: "partially_failed", finished_at: be_present)
    expect_ready_import_job(item)
  end
end

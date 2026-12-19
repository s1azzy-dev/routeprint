require "rails_helper"

RSpec.describe Imports::RecoverRun do
  let(:run) { create(:imports_run, status: "running") }
  let!(:running) { create(:imports_run_item, run:, status: "running") }
  let!(:queued) { create(:imports_run_item, run:, item_key: "queued") }
  let!(:done) { create(:imports_run_item, run:, item_key: "done", status: "succeeded", stats: { "processed_count" => 5 }) }

  it "closes only unfinished items, preserves progress and releases the active source" do
    expect(described_class.call(input: { run_id: run.id })).to be_success
    expect([ running.reload, queued.reload ]).to all(have_attributes(status: "failed", error_code: "abandoned"))
    expect(done.reload.status).to eq("succeeded")
    expect(run.reload).to have_attributes(status: "partially_failed", failed_item_count: 2)
    expect(run.stats.fetch("processed_count")).to eq(5)
    expect(create(:imports_run, source: run.source)).to be_status_queued
  end

  it "rejects repeated recovery and ignores late jobs without rewriting history" do
    described_class.call(input: { run_id: run.id })
    finished = run.reload.finished_at
    expect(described_class.call(input: { run_id: run.id })).to be_failure
    expect(Imports::ProcessRunItem.call(input: { run_item_id: queued.id }).value!).to include(skipped: true)
    expect(run.reload.finished_at).to eq(finished)
  end

  it "rejects an unknown run" do
    expect(described_class.call(input: { run_id: -1 })).to be_failure
  end
end

require "rails_helper"
require "rake"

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

  it "requires explicit worker shutdown confirmation in the operator task" do
    Rake.with_application do
      load Rails.root.join("lib/tasks/imports.rake")
      task = Rake::Task["imports:recover"]
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with("RUN_ID", "").and_return(run.id.to_s)
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("WORKERS_STOPPED").and_return(nil, "yes")
      expect { task.execute }.to raise_error(SystemExit).and output(/Stop import workers/).to_stderr
      expect(run.reload).to be_status_running
      expect { task.execute }.to output(/partially_failed/).to_stdout
    end
  end

  it "rejects an unknown run" do
    expect(described_class.call(input: { run_id: -1 })).to be_failure
  end
end

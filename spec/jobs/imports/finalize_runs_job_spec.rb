require "rails_helper"

RSpec.describe Imports::FinalizeRunsJob do
  it "waits for all terminal items and aggregates once without touching items" do
    run = create(:imports_run, status: "running")
    item = create(:imports_run_item, run:, status: "running", started_at: 4.hours.ago)
    create(:imports_run_item, run:, item_key: "done", status: "succeeded")

    described_class.perform_now
    expect(run.reload).to be_status_running
    expect(item.reload).to be_status_running

    item.update!(status: "failed")
    expect { described_class.perform_now }.not_to change { item.reload.attributes }
    expect(run.reload).to be_status_partially_failed
    expect { described_class.perform_now }.not_to change { run.reload.finished_at }
  end
end

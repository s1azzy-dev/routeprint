require "rails_helper"

RSpec.describe Imports::RunItemJob, type: :job do
  include_context "with Solid Queue"

  it "blocks duplicate delivery for one item without blocking another" do
    first = create(:imports_run_item)
    second = create(:imports_run_item, run: first.run, item_key: "second")
    jobs = [ first, first, second ].map { |item| described_class.perform_later(item.id) }

    expect(SolidQueue::ReadyExecution.joins(:job).pluck("solid_queue_jobs.active_job_id"))
      .to contain_exactly(jobs.first.job_id, jobs.last.job_id)
    expect(SolidQueue::BlockedExecution.sole.job.active_job_id).to eq(jobs.second.job_id)
  end
end

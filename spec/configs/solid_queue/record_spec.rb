# frozen_string_literal: true

require "rails_helper"

RSpec.describe SolidQueue::Record do
  %w[development production].each do |environment|
    it "configures durable jobs in #{environment}" do
      config = Rails.root.join("config/environments/#{environment}.rb").read
      expect(config).to match(/^\s*config\.active_job\.queue_adapter = :solid_queue$/)
    end
  end

  it "stores an executable ID-only import job in the queue database" do
    item = create(:imports_run_item)
    job = Imports::RunItemJob.new(item.id)
    ActiveJob::QueueAdapters::SolidQueueAdapter.new.enqueue(job)

    stored = SolidQueue::Job.find_by!(active_job_id: job.job_id)
    expect(stored.queue_name).to eq("imports")
    expect(stored.arguments.fetch("arguments")).to eq([ item.id ])
    expect(stored.ready_execution).to be_present
  end

  it "connects worker records to the prepared queue database" do
    expect(described_class.connection_db_config.name).to eq("queue")
    expect(SolidQueue::Process.table_exists?).to be(true)
  end
end

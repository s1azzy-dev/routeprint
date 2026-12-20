require "rails_helper"

RSpec.describe SolidQueue::RecurringTask do
  %w[development production].each do |environment|
    it "schedules both independent tasks in #{environment}" do
      tasks = ActiveSupport::ConfigurationFile.parse(Rails.root.join("config/recurring.yml")).fetch(environment)
      expect(tasks.fetch("finalize_import_runs")).to include(
        "class" => Imports::FinalizeRunsJob.name, "schedule" => "every minute"
      )
      expect(tasks.fetch("fail_stale_import_items")).to include(
        "class" => Imports::FailStaleRunItemsJob.name, "schedule" => "every 5 minutes"
      )
    end
  end
end

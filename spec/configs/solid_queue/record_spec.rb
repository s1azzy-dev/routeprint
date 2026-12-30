# frozen_string_literal: true

require "open3"
require "rails_helper"

RSpec.describe SolidQueue::Record do
  %w[development production].each do |environment|
    it "boots #{environment} with the durable Solid Queue adapter" do
      env = { "RAILS_ENV" => environment, "SECRET_KEY_BASE_DUMMY" => "1", "DB_HOST" => "127.0.0.1",
              "DATABASE_URL" => nil, "QUEUE_DATABASE_URL" => nil }
      probe = "puts ActiveJob::Base.queue_adapter.class.name"
      output, _, status = Open3.capture3(env, RbConfig.ruby, "-r./config/environment", "-e", probe)

      expect(status).to be_success
      expect(output.lines.last.strip).to eq("ActiveJob::QueueAdapters::SolidQueueAdapter")
    end
  end

  it "connects worker records to the prepared queue database" do
    expect(described_class.connection_db_config.name).to eq("queue")
    expect(SolidQueue::Process.table_exists?).to be(true)
  end
end

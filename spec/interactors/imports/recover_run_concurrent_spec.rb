require "rails_helper"

RSpec.describe Imports::RecoverRun, :concurrent do
  self.use_transactional_tests = false

  let!(:source) { create(:imports_source, key: SecureRandom.uuid) }
  let!(:run) { create(:imports_run, source:, status: "running", started_at: 3.hours.ago) }
  let!(:item) { create(:imports_run_item, run:) }
  let!(:pending) { create(:imports_run_item, run:, item_key: "pending") }

  after do
    pending.destroy!
    item.destroy!
    run.reload.destroy!
    source.reload.destroy!
  end

  it "blocks a new worker until the closing transaction commits" do
    ApplicationRecord.transaction do
      expect(described_class.call(input: { run_id: run.id })).to be_success
      expect(on_another_connection { Imports::ProcessRunItem.call(input: { run_item_id: item.id }) }).to eq(:locked)
    end
    expect(Imports::ProcessRunItem.call(input: { run_item_id: item.id }).value!).to include(skipped: true)
    expect(item.reload.attempts_count).to eq(0)
  end

  it "refuses closure during processing and releases the worker lock afterwards" do
    processor = class_double(Imports::SourceProcessor)
    allow(processor).to receive(:call) do
      expect(recover_elsewhere(run.id).failure[:code]).to eq(:worker_active)
      expect(item.reload).to be_status_running
      Dry::Monads::Success(stats: {})
    end

    expect(Imports::ProcessRunItem.call(input: { run_item_id: item.id }, processor:)).to be_success
    expect(recover_elsewhere(run.id)).to be_success
    expect(item.reload).to be_status_succeeded
    expect(pending.reload).to be_status_failed
  end

  def recover_elsewhere(id)
    on_another_connection { described_class.call(input: { run_id: id }) }
  end

  def on_another_connection
    Thread.new do
      ApplicationRecord.connection_pool.with_connection do |connection|
        connection.transaction do
          connection.execute("SET LOCAL lock_timeout = '500ms'")
          yield
        end
      rescue ActiveRecord::LockWaitTimeout
        :locked
      end
    end.value
  end
end

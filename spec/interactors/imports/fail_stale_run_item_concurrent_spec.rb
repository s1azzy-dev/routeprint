require "rails_helper"

RSpec.describe Imports::FailStaleRunItem, :concurrent do
  self.use_transactional_tests = false

  let!(:source) { create(:imports_source, key: SecureRandom.uuid) }
  let!(:run) { create(:imports_run, source:, status: "running", started_at: 3.hours.ago) }
  let!(:item) { create(:imports_run_item, run:, created_at: 3.hours.ago) }

  after do
    item.destroy!
    run.reload.destroy!
    source.reload.destroy!
  end

  it "blocks a new worker until the closing transaction commits" do
    ApplicationRecord.transaction do
      expect(described_class.call(input: { run_item_id: item.id })).to be_success
      expect(on_another_connection { Imports::ProcessRunItem.call(input: { run_item_id: item.id }) }).to eq(:locked)
    end
    expect(Imports::ProcessRunItem.call(input: { run_item_id: item.id }).value!).to include(skipped: true)
    expect(item.reload.attempts_count).to eq(0)
  end

  it "locks queued items before looking for a Solid Queue claim" do
    allow(Imports::RunItemJob).to receive(:claimed_for?) do |id|
      expect(id).to eq(item.id)
      expect(on_another_connection { Imports::ClaimRunItem.call(input: { run_item_id: item.id }) }).to eq(:locked)
      false
    end
    expect(described_class.call(input: { run_item_id: item.id })).to be_success
    expect(item.reload).to be_status_failed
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

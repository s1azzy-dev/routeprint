require "rails_helper"

RSpec.describe Imports::ClaimRunItem, :concurrent do
  self.use_transactional_tests = false

  it "lets only one of two simultaneous deliveries claim an item" do
    source = create(:imports_source, key: SecureRandom.uuid)
    run = create(:imports_run, source:)
    item = create(:imports_run_item, run:)
    expect(claims(item.id)).to contain_exactly(true, false)
    expect(item.reload.attempts_count).to eq(1)
  ensure
    item&.destroy!
    run&.reload&.destroy!
    source&.reload&.destroy!
  end

  def claims(id)
    ready = Queue.new
    start = Queue.new
    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          described_class.call(input: { run_item_id: id }).value!.fetch(:skipped)
        end
      end
    end
    2.times { ready.pop }
    2.times { start << true }
    threads.map(&:value)
  end
end

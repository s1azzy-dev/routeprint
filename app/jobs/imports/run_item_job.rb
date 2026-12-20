module Imports
  class RunItemJob < ApplicationJob
    queue_as :imports
    limits_concurrency to: 1, key: ->(run_item_id) { run_item_id }, duration: 10.minutes

    # Solid Queue persists the same per-item concurrency key on every delivery.
    def self.claimed_for?(item_ids)
      keys = item_ids.map { |id| new(id).concurrency_key }
      SolidQueue::Job.joins(:claimed_execution).exists?(class_name: name, concurrency_key: keys)
    end

    def perform(run_item_id)
      result = Imports::ProcessRunItem.call(input: { run_item_id: })
      return if result.success?

      failure = result.failure
      raise StandardError, "Import run item failed: #{failure[:code]}"
    end
  end
end

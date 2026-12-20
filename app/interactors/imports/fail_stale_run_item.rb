module Imports
  # Fails an expired item only while it has no Solid Queue claim.
  #
  # @example Imports::FailStaleRunItem.call(input: { run_item_id: item.id })
  # @param input [Hash] persisted item identifier
  class FailStaleRunItem < ApplicationInteractor
    option :input
    option :fail_run_item, default: -> { Imports::FailRunItem }

    class ValidationContract < ApplicationContract
      params do
        required(:run_item_id).filled(:integer)
      end
    end

    def call
      in_transaction do
        # ClaimRunItem takes the same lock before starting work.
        item = RunItem.stale.lock.find_by(id: input.fetch(:run_item_id))
        next Success(skipped: true) unless item
        next Success(skipped: true) if RunItemJob.claimed_for?(item.id)

        fail_run_item.call(input: { item:, error: { code: :abandoned } })
      end
    end
  end
end

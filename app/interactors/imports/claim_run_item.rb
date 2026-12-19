module Imports
  # Claims a queued run item and starts its parent run when necessary.
  #
  # @example
  #   Imports::ClaimRunItem.call(input: { run_item_id: item.id })
  # @param input [Hash] persisted run-item identifier
  class ClaimRunItem < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:run_item_id).filled(:integer)
      end
    end

    def call
      item_id = input.fetch(:run_item_id)
      in_transaction do
        item = Imports::RunItem.lock.find_by(id: item_id)
        next fail_with(code: :run_item_not_found, errors: { run_item_id: [ "not found" ] }) unless item
        next Success(item:, skipped: true, reason: :not_queued) unless item.status_queued?

        claim_item(item)
        Success(item:, skipped: false)
      end
    rescue ActiveRecord::RecordInvalid => error
      fail_with(code: :validation_error, errors: error.record.errors.to_hash)
    end

    private

    def claim_item(item)
      now = Time.current
      item.update!(
        status: "running", started_at: item.started_at || now, finished_at: nil,
        attempts_count: item.attempts_count + 1, error_code: nil, error_message: nil
      )
      run = item.run
      run.with_lock do
        run.update!(status: "running", started_at: run.started_at || now) if run.status_queued?
      end
    end
  end
end

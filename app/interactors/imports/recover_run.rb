module Imports
  # Closes an abandoned run only when the delay has elapsed and no worker holds it.
  #
  # @example Imports::RecoverRun.call(input: { run_id: run.id })
  # @param input [Hash] confirmed active import run identifier
  class RecoverRun < ApplicationInteractor
    option :input
    option :finalize_run, default: -> { Imports::FinalizeRun }

    class ValidationContract < ApplicationContract
      params do
        required(:run_id).filled(:integer)
      end
    end

    def call
      run_id = input.fetch(:run_id)
      in_transaction do
        # Match ClaimRunItem lock order. Later deliveries recheck item status after commit.
        item_ids = Imports::RunItem.active.where(run_id:).order(:id).lock.pluck(:id)
        run = Imports::Run.active.lock.find_by(id: run_id)
        next fail_with(code: :active_run_not_found) unless run

        now = Time.current
        next fail_with(code: :too_early) if run.finalizable_at > now

        yield ensure_unclaimed(item_ids)
        run.items.active.update_all(status: "failed", error_code: "abandoned", finished_at: now, updated_at: now)
        finalize_run.call(input: { run_id: run.id })
      end
    end

    private

    def ensure_unclaimed(item_ids)
      return fail_with(code: :worker_active) if RunItemJob.claimed_for?(item_ids)

      Success()
    rescue ActiveRecord::ConnectionNotEstablished, ActiveRecord::ConnectionTimeoutError, ActiveRecord::StatementInvalid
      fail_with(code: :queue_unavailable)
    end
  end
end

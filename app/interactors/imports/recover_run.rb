module Imports
  # Closes an abandoned run after the operator has stopped import workers.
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
        run = Imports::Run.active.lock.find_by(id: run_id)
        next fail_with(code: :active_run_not_found) unless run

        now = Time.current
        run.items.active.update_all(status: "failed", error_code: "abandoned", finished_at: now, updated_at: now)
        finalize_run.call(input: { run_id: run.id })
      end
    end
  end
end

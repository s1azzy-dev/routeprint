module Imports
  # Finalizes a run after all of its items reach a terminal state.
  #
  # @example
  #   Imports::FinalizeRun.call(input: { run_id: run.id })
  # @param input [Hash] persisted run identifier
  class FinalizeRun < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:run_id).filled(:integer)
      end
    end

    def call
      run = yield find_run
      finalize_run(run)
    end

    private

    def find_run
      run = Imports::Run.find_by(id: input[:run_id])
      return Success(run) if run

      fail_with(code: :run_not_found, errors: { run_id: [ "not found" ] })
    end

    def finalize_run(run)
      run.with_lock { finalize_locked_run(run) }
    end

    def finalize_locked_run(run)
      return Success(run:, finalized: false) unless run.status_queued? || run.status_running?

      items = run.items.reload
      return Success(run:, finalized: false) if items.any? { |item| item.status.in?(%w[queued running]) }

      finalize(run, items)
    end

    def finalize(run, items)
      succeeded_count = items.count(&:status_succeeded?)
      failed_count = items.count(&:status_failed?)
      status = final_status(succeeded_count:, failed_count:)
      stats = run.stats.to_h.merge(
        "total_item_count" => items.size,
        "completed_item_count" => succeeded_count,
        "failed_item_count" => failed_count,
        "excluded_count" => items.sum { |item| item.stats.to_h.fetch("excluded_count", 0).to_i },
        "processed_count" => items.sum { |item| item.stats.to_h.fetch("processed_count", 0).to_i }
      )

      run.update!(
        status:,
        total_item_count: items.size,
        completed_item_count: succeeded_count,
        failed_item_count: failed_count,
        issue_count: run.issues.count,
        stats:,
        finished_at: Time.current
      )

      Success(run:, finalized: true)
    end

    def final_status(succeeded_count:, failed_count:)
      return "partially_failed" if failed_count.positive? && succeeded_count.positive?
      return "failed" if failed_count.positive?

      "succeeded"
    end
  end
end

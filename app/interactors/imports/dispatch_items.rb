module Imports
  # Dispatches committed work and closes the undispatched tail on queue failure.
  #
  # @example Imports::DispatchItems.call(input: { run:, items: })
  # @param input [Hash] persisted run and its new items in dispatch order
  class DispatchItems < ApplicationInteractor
    option :input
    option :finalize_run, default: -> { Imports::FinalizeRun }

    class ValidationContract < ApplicationContract
      params do
        required(:run).filled(type?: Imports::Run)
        required(:items).array(type?: Imports::RunItem)
      end
    end

    def call
      run = input.fetch(:run)
      items = input.fetch(:items)
      items.each_with_index do |item, index|
        next if enqueue(item)

        yield close_undispatched(run, items.drop(index))
        return fail_with(code: :enqueue_failed)
      end

      Success()
    end

    private

    def enqueue(item)
      Imports::RunItemJob.perform_later(item.id)
    rescue SolidQueue::Job::EnqueueError, ActiveJob::EnqueueError
      false
    end

    def close_undispatched(run, items)
      in_transaction do
        now = Time.current
        run.items.status_queued.where(id: items.map(&:id)).update_all(
          status: "failed", error_code: "enqueue_failed", finished_at: now, updated_at: now
        )
        finalize_run.call(input: { run_id: run.id })
      end
    end
  end
end

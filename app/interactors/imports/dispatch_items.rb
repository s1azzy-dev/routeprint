module Imports
  # Dispatches committed work and closes the undispatched tail on queue failure.
  #
  # @example Imports::DispatchItems.call(input: { run:, items: })
  # @param input [Hash] persisted run and its new items in dispatch order
  class DispatchItems < ApplicationInteractor
    option :input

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

        close_undispatched(run, items.drop(index))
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
      now = Time.current
      run.items.status_queued.where(id: items.map(&:id)).update_all(
        status: "failed", error_code: "enqueue_failed", finished_at: now, updated_at: now
      )
    end
  end
end

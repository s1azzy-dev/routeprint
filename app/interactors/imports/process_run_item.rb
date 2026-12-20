module Imports
  # Orchestrates claim, source processing, item completion/failure, and run finalization.
  #
  # @example
  #   Imports::ProcessRunItem.call(input: { run_item_id: item.id })
  # @param input [Hash] persisted run-item identifier
  class ProcessRunItem < ApplicationInteractor
    option :input
    option :claim_run_item, default: -> { Imports::ClaimRunItem }
    option :processor, default: -> { Imports::SourceProcessor }
    option :complete_run_item, default: -> { Imports::CompleteRunItem }
    option :fail_run_item, default: -> { Imports::FailRunItem }
    option :finalize_run, default: -> { Imports::FinalizeRun }

    class ValidationContract < ApplicationContract
      params do
        required(:run_item_id).filled(:integer)
      end
    end

    def call
      item_id = input.fetch(:run_item_id)
      run_id = Imports::RunItem.where(id: item_id).pick(:run_id)
      return fail_with(code: :run_item_not_found) unless run_id

      RunLock.with_worker(run_id) { process_claimed_item(item_id) }
    end

    private

    def process_claimed_item(item_id)
      claimed = yield claim_run_item.call(input: { run_item_id: item_id })
      item = claimed.fetch(:item)
      return Success(item:, skipped: true) if claimed.fetch(:skipped)

      processor_result = process(item)
      if processor_result.success?
        yield complete_run_item.call(input: { item:, **processor_result.value! })
      else
        yield fail_run_item.call(input: { item:, error: processor_result.failure })
      end

      yield finalize_run.call(input: { run_id: item.run_id })
      Success(item:, skipped: false)
    end

    def process(item)
      processor.call(input: { run: item.run, item: })
    rescue StandardError => error
      Rails.logger.error("Imports::ProcessRunItem processor_error run_item_id=#{item.id} class=#{error.class.name}")
      Failure(code: :processor_error, errors: { exception_class: [ error.class.name ] })
    end
  end
end

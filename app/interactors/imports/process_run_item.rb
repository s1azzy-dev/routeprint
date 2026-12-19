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
      claimed = yield claim_run_item.call(input:)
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

    private

    def process(item)
      processor.call(input: { run: item.run, item: })
    rescue StandardError => error
      Rails.logger.error(
        "Imports::ProcessRunItem processor_error " \
        "run_item_id=#{item.id} " \
        "#{error.full_message(highlight: false, order: :top)}"
      )
      Failure(
        code: :processor_error,
        errors: {
          exception_class: [ error.class.name ],
          exception_message: [ error.message.to_s ],
          backtrace: Array(error.backtrace)
        }
      )
    end
  end
end

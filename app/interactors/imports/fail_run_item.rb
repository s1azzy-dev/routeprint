module Imports
  # Marks a run item as failed and stores its allowlisted failure metadata.
  #
  # @example
  #   Imports::FailRunItem.call(input: { item:, error: { code: :parse_error, errors: {} } })
  # @param input [Hash] run item and failure result or exception
  class FailRunItem < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:item).filled(type?: Imports::RunItem)
        required(:error).filled
      end
    end

    def call
      item = input.fetch(:item)
      error = input.fetch(:error)

      item.update!(
        status: "failed",
        finished_at: Time.current,
        error_code: error_code_for(error),
        error_message: error_message_for(error)
      )

      Success(item)
    rescue ActiveRecord::RecordInvalid => record_error
      fail_with(code: :validation_error, errors: record_error.record.errors.to_hash)
    end

    private

    def error_code_for(error)
      code = error[:code] if error.is_a?(Hash)
      code.is_a?(Symbol) ? code.to_s : "processor_error"
    end

    def error_message_for(error)
      return {}.to_json unless error.is_a?(Hash)

      errors = error.fetch(:errors, {})
      details = errors.slice(:row_number, :page_number, :artifact_id).transform_values do |values|
        Array(values).select { |value| value.is_a?(Integer) && value.positive? }.take(1)
      end
      if error[:code] == :processor_error
        name = Array(errors[:exception_class]).first
        details[:exception_class] = [ name ] if name.is_a?(String) && name.match?(/\A[A-Z][\w:]{0,127}\z/)
      end
      details.compact_blank.to_json
    end
  end
end

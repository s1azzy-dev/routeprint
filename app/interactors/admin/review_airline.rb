module Admin
  # Applies one administrator decision to a pending carrier under a row lock.
  #
  # @example Admin::ReviewAirline.call(input: { actor:, airline:, decision: "approve" })
  # @param input [Hash] reviewer, pending carrier, decision and optional merge target
  class ReviewAirline < ApplicationInteractor
    option :input
    option :relink, default: -> { Flights::RelinkCarrier }

    class ValidationContract < ApplicationContract
      params do
        required(:actor).filled(type?: User)
        required(:airline).filled(type?: Airline)
        required(:decision).filled(:string, included_in?: %w[approve reject merge])
        optional(:target_id).maybe(:string)
      end
    end

    def call
      actor, airline, decision, target_id = input.values_at(:actor, :airline, :decision, :target_id)
      in_transaction do
        airline.lock!
        return fail_with(code: :not_authorized) unless actor.active? && AirlinePolicy.new(actor, airline).update?

        target = yield move_references(actor, airline, target_id) if decision == "merge"
        status = { "approve" => "approved", "reject" => "rejected", "merge" => "merged" }.fetch(decision)
        airline.update!(review_status: status, reviewed_by: actor, reviewed_at: Time.current,
          merged_into: target, pending_fingerprint: nil)
        Success(airline:)
      end
    rescue ActiveRecord::RecordInvalid => error
      fail_with(code: :validation_error, errors: error.record.errors.to_hash)
    end

    private

    def move_references(actor, source, target_id)
      target = Airline.find_by(id: target_id, review_status: "approved", record_kind: "catalog")
      return fail_with(code: :invalid_target) unless target

      yield relink.call(input: { actor:, source:, target: })
      Success(target)
    end
  end
end

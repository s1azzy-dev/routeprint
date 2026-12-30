module Admin
  # Applies one administrator decision to a pending carrier under a row lock.
  #
  # @example Admin::ReviewAirline.call(input: { actor:, airline:, decision: "approve" })
  # @param input [Hash] reviewer, pending carrier, decision and optional merge target
  class ReviewAirline < ApplicationInteractor
    REVIEW_STATUSES = { "approve" => "approved", "reject" => "rejected", "merge" => "merged" }.freeze

    option :input
    option :relink, default: -> { Flights::RelinkCarrier }

    class ValidationContract < ApplicationContract
      params do
        required(:actor).filled(type?: User)
        required(:airline).filled(type?: Airline)
        required(:decision).filled(:string, included_in?: REVIEW_STATUSES.keys)
        optional(:target_id).maybe(:string)
      end
    end

    def call
      actor, airline, decision, target_id = input.values_at(:actor, :airline, :decision, :target_id)

      in_transaction do
        yield lock_candidate(airline, actor)
        target = yield move_references(actor, airline, target_id) if decision == "merge"
        yield update_airline(airline, actor:, decision:, target:)

        Success(airline:)
      end
    end

    private

    def lock_candidate(airline, actor)
      return fail_with(code: :not_authorized) unless actor.active? && actor.admin?

      airline.lock!
      return Success() if airline.pending_catalog?

      fail_with(code: :not_authorized)
    end

    def update_airline(airline, actor:, decision:, target:)
      attributes = {
        review_status: REVIEW_STATUSES.fetch(decision), reviewed_by: actor,
        reviewed_at: Time.current, merged_into: target, pending_fingerprint: nil
      }
      return Success() if airline.update(attributes)

      fail_with(code: :validation_error, errors: airline.errors.to_hash)
    end

    def move_references(actor, source, target_id)
      target = Airline.find_by(id: target_id, review_status: "approved", record_kind: "catalog")
      return fail_with(code: :invalid_target) unless target

      yield relink.call(input: { actor:, source:, target: })
      Success(target)
    end
  end
end

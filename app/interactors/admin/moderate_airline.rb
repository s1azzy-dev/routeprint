module Admin
  # Routes an authorized moderation request to correction or final review.
  #
  # @example Admin::ModerateAirline.call(input: { actor:, airline:, decision: "approve", attributes: {} })
  # @param input [Hash] reviewer, candidate, decision and permitted action fields
  class ModerateAirline < ApplicationInteractor
    DECISIONS = [ "edit", *ReviewAirline::REVIEW_STATUSES.keys ].freeze

    option :input
    option :correct_airline, default: -> { Admin::CorrectAirline }
    option :review_airline, default: -> { Admin::ReviewAirline }

    class ValidationContract < ApplicationContract
      params do
        required(:actor).filled(type?: User)
        required(:airline).filled(type?: Airline)
        required(:decision).filled(:string, included_in?: DECISIONS)
        required(:attributes).hash
      end
    end

    def call
      actor, airline, decision, attributes = input.values_at(:actor, :airline, :decision, :attributes)

      if decision == "edit"
        fields = attributes.slice(:name, :code, :country_code, :operational_status)
        correct_airline.call(input: fields.merge(airline:))
      else
        review_airline.call(input: { actor:, airline:, decision:, target_id: attributes[:target_id] })
      end
    end
  end
end

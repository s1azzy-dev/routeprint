module Admin
  # Corrects the current pending submission while preserving original evidence.
  #
  # @example Admin::CorrectAirline.call(input: { actor:, airline:, name: "Jet", operational_status: "active" })
  # @param input [Hash] reviewer, carrier and replacement candidate fields
  class CorrectAirline < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:actor).filled(type?: User)
        required(:airline).filled(type?: Airline)
        required(:name).filled(:string, max_size?: 160)
        required(:operational_status).filled(:string)
        optional(:code).maybe(:string)
        optional(:country_code).maybe(:string)
      end
    end

    def call
      actor, airline, name, status = input.values_at(:actor, :airline, :name, :operational_status)
      code = input[:code].to_s.strip.upcase.presence
      country_code = input[:country_code].to_s.strip.upcase.presence
      country = Country.find_by(code: country_code) if country_code
      return fail_with(code: :invalid_country) if country_code && !country

      in_transaction do
        airline.lock!
        return fail_with(code: :not_authorized) unless actor.active? && AirlinePolicy.new(actor, airline).update?

        fingerprint = Airline.pending_fingerprint(name: name.squish, code:, country:)
        airline.update!(name:, country:, operational_status: status, pending_fingerprint: fingerprint)
        replace_code(airline, code)
        Success(airline:)
      end
    rescue ActiveRecord::RecordInvalid => error
      fail_with(code: :validation_error, errors: error.record.errors.to_hash)
    rescue ActiveRecord::RecordNotUnique
      fail_with(code: :duplicate_candidate)
    end

    private

    def replace_code(airline, code)
      assignment = airline.designators.first
      if code
        (assignment || airline.designators.build).update!(system: code.length == 2 ? "iata" : "icao", code:)
      else
        assignment&.destroy!
      end
    end
  end
end

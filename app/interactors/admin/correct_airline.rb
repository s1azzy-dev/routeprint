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

      in_transaction do
        yield lock_candidate(airline, actor)
        country = yield resolve_country(country_code)
        assignment = yield prepare_designator(airline, code)
        yield update_airline(airline, name:, status:, country:, code:)
        yield save_designator(assignment, code)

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

    def resolve_country(code)
      return Success(nil) unless code

      country = Country.find_by(code:)
      return Success(country) if country

      fail_with(code: :invalid_country)
    end

    def prepare_designator(airline, code)
      assignment = airline.designators.first
      return Success(assignment) unless code

      assignment ||= airline.designators.build
      assignment.assign_attributes(system: code.length == 2 ? "iata" : "icao", code:)
      return Success(assignment) if assignment.valid?

      fail_with(code: :validation_error, errors: assignment.errors.to_hash)
    end

    def update_airline(airline, name:, status:, country:, code:)
      fingerprint = Airline.pending_fingerprint(name: name.squish, code:, country:)
      return Success() if airline.update(name:, country:, operational_status: status, pending_fingerprint: fingerprint)

      fail_with(code: :validation_error, errors: airline.errors.to_hash)
    rescue ActiveRecord::RecordNotUnique
      fail_with(code: :duplicate_candidate)
    end

    def save_designator(assignment, code)
      return Success() unless assignment
      saved = code ? assignment.save : assignment.destroy
      return Success() if saved

      fail_with(code: :validation_error, errors: assignment.errors.to_hash)
    end
  end
end

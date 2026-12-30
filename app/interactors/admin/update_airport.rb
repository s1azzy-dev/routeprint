module Admin
  # Updates canonical place and airport fields as one admin action.
  #
  # @example
  #   Admin::UpdateAirport.call(input: { airport:, attributes: })
  # @param input [Hash] airport record and permitted editable attributes
  class UpdateAirport < ApplicationInteractor
    option :input

    PLACE_ATTRIBUTES = %i[name municipality_name region_code time_zone].freeze
    AIRPORT_ATTRIBUTES = %i[operational_status iata_code icao_code].freeze

    class ValidationContract < ApplicationContract
      params do
        required(:airport).filled(type?: Airport)
        required(:attributes).hash
      end
    end

    def call
      airport = input.fetch(:airport)
      attributes = input.fetch(:attributes).symbolize_keys

      in_transaction do
        yield resolve_country(airport.place, attributes[:country_code]) if attributes.key?(:country_code)
        yield update_place(airport.place, attributes)
        yield update_airport(airport, attributes)

        Success(airport:)
      end
    end

    private

    def resolve_country(place, code)
      country = Country.find_by(code:)
      if country
        place.country = country
        return Success()
      end

      place.errors.add(:country_code, :invalid)
      fail_with(code: :validation_error, errors: place.errors.to_hash)
    end

    def update_place(place, attributes)
      return Success() if place.update(attributes.slice(*PLACE_ATTRIBUTES))

      fail_with(code: :validation_error, errors: place.errors.to_hash)
    end

    def update_airport(airport, attributes)
      return Success() if airport.update(attributes.slice(*AIRPORT_ATTRIBUTES))

      fail_with(code: :validation_error, errors: airport.errors.to_hash)
    end
  end
end

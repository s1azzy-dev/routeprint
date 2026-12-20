module Imports
  module OurAirports
    module Airports
      # Checks whether a normalized OurAirports facility belongs in the catalog.
      class Eligibility
        FIXED_WING_TYPES = %w[large_airport medium_airport small_airport closed_airport].freeze

        # A closed row alone does not establish historical fixed-wing use.
        def self.excluded?(type, linked:)
          type = type.to_s.strip
          %w[heliport balloonport seaplane_base].include?(type) || (!linked && %w[closed closed_airport].include?(type))
        end

        # @return [Dry::Monads::Result] normalized facility or an exclusion failure
        def self.call(normalized)
          type = normalized.fetch("airport_type")
          return Dry::Monads::Failure(code: :excluded_facility, errors: { airport_type: [ type ] }) unless FIXED_WING_TYPES.include?(type)

          Dry::Monads::Success(normalized)
        end
      end
    end
  end
end

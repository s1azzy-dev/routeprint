module Imports
  module OurAirports
    module Airports
      # Applies one normalized OurAirports record to the canonical airport catalog.
      #
      # @example
      #   Imports::OurAirports::Airports::ApplyRecord.call(input: { source_record: })
      # @param input [Hash] normalized source record to apply
      class ApplyRecord < ApplicationInteractor
        option :input

        class ValidationContract < ApplicationContract
          params do
            required(:source_record).filled(type?: Imports::SourceRecord)
          end
        end

        def call
          source_record = input.fetch(:source_record)
          normalized = source_record.normalized_payload.to_h
          in_transaction do
            country = yield find_country(normalized.fetch("country_code"))
            link = source_record.airport_source_link
            airport, strategy = yield resolve_airport(link:, normalized:, source_id: source_record.source_id)
            yield update_canonical_records(airport, normalized, country:)
            yield persist_source_link(source_record:, airport:, strategy:) unless link
            yield persist(source_record, status: "applied")

            Success(airport:, match_strategy: strategy)
          end
        end

        private

        def persist_source_link(source_record:, airport:, strategy:)
          persist(source_record.build_airport_source_link,
            airport:,
            match_strategy: strategy,
            confidence: strategy == "created_from_source" ? 1.0 : 0.95,
            matched_at: Time.current
          )
        end

        def resolve_airport(link:, normalized:, source_id:)
          return Success([ link.airport, link.match_strategy ]) if link

          candidates = matching_airports(normalized).reject do |airport|
            airport.airport_source_links.joins(:source_record).merge(Imports::SourceRecord.where(source_id:)).exists?
          end
          if candidates.many?
            return fail_with(code: :ambiguous_code_match, errors: { codes: [ "multiple canonical airports share the incoming code" ] })
          end
          return Success([ candidates.first, "unambiguous_match" ]) if candidates.one?

          Success([ Place.new.build_airport, "created_from_source" ])
        end

        def matching_airports(normalized)
          scopes = []
          scopes << Airport.where(iata_code: normalized["iata_code"]) if normalized["iata_code"].present?
          scopes << Airport.where(icao_code: normalized["icao_code"]) if normalized["icao_code"].present?
          scopes.flat_map(&:to_a).uniq { |airport| airport.place_id }
        end

        def find_country(code)
          country = Country.find_by(code:)
          return Success(country) if country

          fail_with(code: :country_not_found, errors: { country_code: [ code ] })
        end

        def update_canonical_records(airport, normalized, country:)
          place = airport.place
          attributes = {
            kind: "airport",
            name: normalized.fetch("name"),
            municipality_name: normalized["municipality_name"],
            country:,
            region_code: normalized["region_code"],
            continent_code: normalized["continent_code"],
            location: point(normalized.fetch("longitude"), normalized.fetch("latitude"))
          }

          if normalized["time_zone"].present?
            attributes[:time_zone] = normalized["time_zone"]
            attributes[:time_zone_source] = normalized["time_zone_source"] || "source"
            attributes[:time_zone_verified_at] = Time.current
          end

          yield persist(place, attributes)
          persist(airport,
            operational_status: normalized.fetch("operational_status"),
            iata_code: normalized["iata_code"],
            icao_code: normalized["icao_code"]
          )
        end

        def point(longitude, latitude)
          RGeo::Geographic.spherical_factory(srid: 4326).point(longitude, latitude)
        end

        def persist(record, attributes)
          return Success() if record.update(attributes)

          fail_with(code: :validation_error, errors: record.errors.to_hash)
        end
      end
    end
  end
end

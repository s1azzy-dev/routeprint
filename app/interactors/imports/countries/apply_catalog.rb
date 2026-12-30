# frozen_string_literal: true

module Imports
  module Countries
    # Applies a complete staged country-catalog package to canonical records.
    #
    # @example Imports::Countries::ApplyCatalog.call(input: { run_id: run.id })
    # @param input [Hash] composite country-catalog run identifier
    class ApplyCatalog < ApplicationInteractor
      option :input
      option :persist_source_record, default: -> { Imports::PersistSourceRecord }

      OVERRIDES = YAML.safe_load_file(Rails.root.join("config/imports/country_name_overrides.yml")).freeze

      class ValidationContract < ApplicationContract
        params do
          required(:run_id).filled(:integer)
        end
      end

      def call
        run = yield find_run(input.fetch(:run_id))
        countries = country_records(run)
        names = country_name_records(run)
        yield apply_overrides(run, countries, names)
        yield validate_names(countries:, names:)
        apply(countries:, names:)
      end

      private

      def find_run(run_id)
        run = Imports::Run.find_by(id: run_id, source: Imports::Source.find_by(key: source_key))
        return Success(run) if run

        fail_with(code: :country_catalog_run_not_found, errors: { run_id: [ "not found" ] })
      end

      def country_records(run)
        run.source_records.where(record_kind: "country").order(:id).to_a
      end

      def country_name_records(run)
        run.source_records.where(record_kind: "country_name").order(:id).index_by do |record|
          payload = record.normalized_payload
          [ payload.fetch("code"), payload.fetch("locale") ]
        end
      end

      def apply_overrides(run, countries, names)
        countries.each do |country|
          code = country.normalized_payload.fetch("code")
          override = OVERRIDES[code]
          next unless override && override.fetch("membership_id") == country.external_uid

          yield supplement_names(run, names, code, override)
        end
        Success()
      end

      def supplement_names(run, names, code, override)
        override.fetch("names").each do |locale, name|
          next if names.key?([ code, locale ])

          payload = { "code" => code, "locale" => locale, "name" => name }
          record = {
            record_kind: "country_name", external_uid: "#{locale}:#{code}", normalized_payload: payload,
            raw_payload: payload.merge("provider" => "routeprint", "membership_id" => override.fetch("membership_id"))
          }
          persisted = yield persist_source_record.call(input: { source: run.source, run:, record: })
          names[[ code, locale ]] = persisted.fetch(:source_record)
        end
        Success()
      end

      def validate_names(countries:, names:)
        return fail_with(code: :country_catalog_incomplete, errors: { country_codes: [ "no country records" ] }) if countries.empty?

        missing = countries.flat_map do |record|
          code = record.normalized_payload.fetch("code")
          I18n.available_locales.map(&:to_s).filter_map { |locale| code unless names[[ code, locale ]] }
        end.uniq
        return Success() if missing.empty?

        fail_with(code: :country_catalog_incomplete, errors: { country_codes: missing.sort })
      end

      def apply(countries:, names:)
        in_transaction do
          countries.each do |record|
            country = yield apply_country(record)
            yield apply_names(country, names)
            yield mark_applied(record)
          end

          Success(applied: true, country_count: countries.size)
        end
      end

      def apply_country(record)
        payload = record.normalized_payload
        country = Country.find_or_initialize_by(code: payload.fetch("code"))
        yield persist(country, name: payload.fetch("name"), continent_code: payload.fetch("continent_code"))
        link = record.country_source_link || record.build_country_source_link
        yield persist(link, country:, matched_at: Time.current)

        Success(country)
      end

      def apply_names(country, names)
        I18n.available_locales.map(&:to_s).each do |locale|
          record = names.fetch([ country.code, locale ])
          country_name = country.country_names.find_or_initialize_by(locale:)
          yield persist(country_name, name: record.normalized_payload.fetch("name"))
          link = record.country_name_source_link || record.build_country_name_source_link
          yield persist(link, country_name:, matched_at: Time.current)
          yield mark_applied(record)
        end
        Success()
      end

      def mark_applied(record)
        persist(record, status: "applied")
      end

      def persist(record, attributes)
        return Success() if record.update(attributes)

        fail_with(code: :validation_error, errors: record.errors.to_hash)
      end

      def source_key
        ApplicationConfig.config.imports.countries.source_key
      end
    end
  end
end

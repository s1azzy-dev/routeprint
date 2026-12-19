# frozen_string_literal: true

require "net/http"
require "stringio"
require "uri"

module Imports
  module Countries
    # Downloads one server-defined country-catalog artifact through an allowlisted host.
    #
    # @example Imports::Countries::Download.call(input: { run:, item:, artifact_key: "ourairports_countries", provider_key: "ourairports", dataset_key: "countries", source_url: url, filename: "countries.csv", content_type: "text/csv" })
    # @param input [Hash] server-defined country-catalog artifact descriptor
    class Download < ApplicationInteractor
      option :input
      option :capture_artifact, default: -> { Imports::CaptureArtifact }

      MAX_BYTES = 64 * 1024 * 1024

      class ValidationContract < ApplicationContract
        params do
          required(:run).filled(type?: Imports::Run)
          required(:item).filled(type?: Imports::RunItem)
          required(:artifact_key).filled(:string)
          required(:provider_key).filled(:string)
          required(:dataset_key).filled(:string)
          required(:source_url).filled(:string)
          required(:filename).filled(:string)
          required(:content_type).filled(:string)
          optional(:locale).maybe(:string)
        end
      end

      def call
        uri = yield parse_uri(input.fetch(:source_url))
        yield validate_uri(uri, input.fetch(:provider_key))
        body = yield Imports::BoundedDownload.call(uri:, limit: MAX_BYTES)

        capture_artifact.call(
          input: {
            run: input.fetch(:run),
            run_item: input.fetch(:item),
            kind: "source_dump",
            io: StringIO.new(body),
            filename: input.fetch(:filename),
            content_type: input.fetch(:content_type),
            source_url: input.fetch(:source_url),
            metadata: metadata
          }
        )
      end

      private

      def metadata
        {
          "artifact_key" => input.fetch(:artifact_key),
          "provider" => input.fetch(:provider_key),
          "dataset" => input.fetch(:dataset_key),
          "locale" => input[:locale]
        }.compact
      end

      def parse_uri(source_url)
        Success(URI.parse(source_url))
      rescue URI::InvalidURIError
        fail_with(code: :invalid_source_url, errors: { source_url: [ "is not a valid URL" ] })
      end

      def validate_uri(uri, provider_key)
        return Success(uri) if provider_key == "ourairports" && OurAirports::SourceUrl.allowed?(uri, "countries")
        if provider_key == "unicode_cldr" && uri.is_a?(URI::HTTPS) && uri.host == "raw.githubusercontent.com" &&
            uri.port == 443 && !uri.userinfo && uri.path.start_with?("/unicode-org/cldr-json/")
          return Success(uri)
        end

        fail_with(code: :invalid_source_url, errors: { source_url: [ "is not an allowed HTTPS source URL" ] })
      end
    end
  end
end

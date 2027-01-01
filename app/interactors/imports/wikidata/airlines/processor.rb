# frozen_string_literal: true

require "stringio"

module Imports
  module Wikidata
    module Airlines
      # Runs the bounded Wikidata airline pipeline from pages through canonical apply.
      #
      # @example
      #   Imports::Wikidata::Airlines::Processor.call(input: { run:, item: })
      # @param input [Hash] import run and its catalog run item
      class Processor < ApplicationInteractor
        INVALID_EVIDENCE = %i[missing_name ambiguous_name invalid_designator].freeze

        option :input
        option :parser, default: -> { Imports::Wikidata::Airlines::Parser }
        option :normalizer, default: -> { Imports::Wikidata::Airlines::Normalizer }
        option :persist_source_record, default: -> { Imports::PersistSourceRecord }
        option :apply_record, default: -> { Imports::Wikidata::Airlines::ApplyRecord }
        option :reconcile_missing_upstream, default: -> { Imports::ReconcileMissingUpstream }
        option :downloader, default: -> { Imports::Wikidata::Airlines::DownloadPage }

        class ValidationContract < ApplicationContract
          params do
            required(:run).filled(type?: Imports::Run)
            required(:item).filled(type?: Imports::RunItem)
          end
        end

        def call
          run = input.fetch(:run)
          item = input.fetch(:item)
          pages = yield acquire_and_parse_pages(run:, item:)
          source_records = yield persist_raw_records(run:, pages:)
          processed = yield normalize_and_apply(run:, item:, source_records:)
          return fail_with(code: :incomplete_snapshot) if processed.zero?

          stats = {
            "processed_count" => processed,
            "excluded_count" => source_records.size - processed,
            "succeeded_count" => processed,
            "issue_count" => run.issues.where(run_item: item).count
          }

          Success(stats:)
        end

        private

        def acquire_and_parse_pages(run:, item:)
          params = run.params.to_h
          page_size = Integer(params.fetch("page_size"))
          max_pages = Integer(params.fetch("max_pages"))
          after_qid = nil
          pages = []

          (1..max_pages).each do |page_number|
            artifact = yield find_or_download_page(run:, item:, params:, page_number:, after_qid:, page_size:)
            page = yield parse_page(artifact:, page_number:)
            if after_qid && page.fetch(:records).any? { |row| row.fetch(:raw_payload).fetch("qid") <= after_qid }
              return fail_with(code: :non_advancing_page_cursor, errors: { page_number: [ page_number ] })
            end

            pages << page
            return Success(pages) if page.fetch(:qid_count) < page_size

            after_qid = page.fetch(:last_qid)
          end

          fail_with(code: :source_page_limit_exceeded, errors: { max_pages: [ max_pages ] })
        rescue ArgumentError, KeyError => error
          fail_with(code: :invalid_run_params, errors: { params: [ error.message ] })
        end

        def find_or_download_page(run:, item:, params:, page_number:, after_qid:, page_size:)
          artifact = item.artifacts.where(kind: "source_dump").order(:created_at).detect do |candidate|
            metadata = candidate.metadata.to_h
            metadata["page_number"].to_i == page_number &&
              metadata["query_version"].to_s == params.fetch("query_version").to_s &&
              metadata["query_sha256"].to_s == params.fetch("query_sha256").to_s &&
              metadata["after_qid"].presence == after_qid
          end
          return Success(artifact) if artifact&.file&.attached?

          result = downloader.call(
            input: {
              run:,
              item:,
              endpoint_url: params.fetch("endpoint_url"),
              page_number:,
              after_qid:,
              page_size:,
              query_sha256: params.fetch("query_sha256")
            }
          )
          return result if result.failure?

          Success(result.value!.fetch(:artifact))
        end

        def parse_page(artifact:, page_number:)
          Success(parser.call(StringIO.new(artifact.file.download)))
        rescue JSON::ParserError, Parser::FormatError => error
          fail_with(code: :parse_error, errors: { page_number: [ page_number ], message: [ error.message.to_s.truncate(500) ] })
        end

        def persist_raw_records(run:, pages:)
          in_transaction do
            records = pages.flat_map { |page| page.fetch(:records) }.map do |record|
              raw_payload = record.fetch(:raw_payload)
              result = yield persist_source_record.call(
                input: {
                  phase: "raw", source: run.source, run:,
                  record: { record_kind: "airline", external_uid: raw_payload.fetch("qid"), raw_payload: }
                }
              )
              result.fetch(:source_record)
            end
            Success(records)
          end
        end

        def normalize_and_apply(run:, item:, source_records:)
          ambiguous = ambiguous_new_ids(run.source, source_records)

          in_transaction do
            processed = 0
            source_records.each do |record|
              applied = yield process_record(run:, item:, record:, ambiguous: ambiguous.include?(record.id))
              processed += 1 if applied
            end

            # Keep diagnostics for an entirely quarantined snapshot without reconciling it.
            yield reconcile_missing_upstream.call(input: { run: }) if processed.positive? && run.mode_full?
            Success(processed)
          end
        end

        def ambiguous_new_ids(source, records)
          groups = records.group_by { |record| record.raw_payload["name"]&.squish&.downcase }
          groups.delete(nil)
          duplicates = groups.values.select(&:many?).flatten.map(&:id).to_set
          duplicates.subtract(source.source_records.joins(:airline_source_link).pluck(:id))
        end

        def process_record(run:, item:, record:, ambiguous:)
          result = normalizer.call(record.raw_payload)
          if result.failure? && INVALID_EVIDENCE.include?(result.failure.fetch(:code))
            return quarantine(run:, item:, record:, code: result.failure.fetch(:code))
          end
          normalized = yield result
          return quarantine(run:, item:, record:, code: :ambiguous_airline_match) if ambiguous

          persisted = yield persist_source_record.call(
            input: { source: run.source, run:, record: normalized.merge(raw_payload: record.raw_payload) }
          )
          source_record = persisted.fetch(:source_record)
          applied = apply_record.call(input: { source_record:, run:, item: })
          if applied.failure? && applied.failure.fetch(:code) == :ambiguous_airline_match
            return quarantine(run:, item:, record: source_record, code: :ambiguous_airline_match)
          end

          yield applied
          Success(true)
        end

        def quarantine(run:, item:, record:, code:)
          return fail_with(code: :validation_error, errors: record.errors.to_hash) unless record.update(status: "unresolved")

          stage = INVALID_EVIDENCE.include?(code) ? "normalize" : "match"
          issue = run.issues.find_or_initialize_by(run_item: item, source_record: record, stage:, code: code.to_s)
          issue.assign_attributes(severity: "error", status: "open", message: "Wikidata airline record failed #{stage}", details: {})
          return fail_with(code: :validation_error, errors: issue.errors.to_hash) unless issue.save

          Success(false)
        end
      end
    end
  end
end

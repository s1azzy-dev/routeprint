module Imports
  # Persists one source record and, for normalized data, its changed snapshot.
  #
  # @example
  #   Imports::PersistSourceRecord.call(input: { source:, run:, record: })
  # @param input [Hash] source, run, record payload, and optional raw phase
  class PersistSourceRecord < ApplicationInteractor
    option :input

    class ValidationContract < ApplicationContract
      params do
        required(:source).filled(type?: Imports::Source)
        required(:run).filled(type?: Imports::Run)
        required(:record).filled(:hash)
        optional(:phase).filled(:string)
      end
    end

    def call
      source = input.fetch(:source)
      run = input.fetch(:run)
      record = input.fetch(:record)
      phase = input.fetch(:phase, "normalized")
      return persist_raw_record(source:, run_id: run.id, record:) if phase.to_sym == :raw

      persist_normalized_record(source:, run:, record:)
    end

    private

    def persist_normalized_record(source:, run:, record:)
      now = Time.current
      raw_payload = record.fetch(:raw_payload)
      normalized_payload = record.fetch(:normalized_payload)
      checksum = record[:checksum] || Imports::PayloadDigest.checksum(raw_payload:, normalized_payload:)

      source_record = source.source_records.find_or_initialize_by(
        record_kind: record.fetch(:record_kind),
        external_uid: record.fetch(:external_uid)
      )
      changed = source_record.new_record? || source_record.checksum != checksum
      previous_status = source_record.status

      source_record.assign_attributes(
        status: previous_status == "applied" && !changed ? "applied" : "staged",
        checksum:,
        raw_payload:,
        normalized_payload:,
        last_seen_at: now,
        last_import_run_id: run.id
      )
      source_record.first_seen_at ||= now
      source_record.last_changed_at = now if changed

      return fail_with(code: :validation_error, errors: source_record.errors.to_hash) unless source_record.save

      snapshot = if changed
        source_record.snapshots.create!(
          run:,
          checksum:,
          raw_payload:,
          normalized_payload:,
          captured_at: now
        )
      end

      Success(source_record:, snapshot:, changed:)
    rescue ActiveRecord::RecordNotUnique
      retry
    rescue KeyError => error
      fail_with(code: :validation_error, errors: { record: [ error.message ] })
    end

    def persist_raw_record(source:, run_id:, record:)
      now = Time.current
      raw_payload = record.fetch(:raw_payload)
      source_record = source.source_records.find_or_initialize_by(
        record_kind: record.fetch(:record_kind),
        external_uid: record.fetch(:external_uid)
      )

      # Assigning the run object makes Rails scan its growing inverse collection for each existing row.
      source_record.assign_attributes(status: "staged", raw_payload:, last_seen_at: now, last_import_run_id: run_id)
      if source_record.new_record?
        source_record.assign_attributes(
          checksum: Imports::PayloadDigest.checksum(raw_payload:, normalized_payload: {}),
          normalized_payload: {},
          first_seen_at: now,
          last_changed_at: now
        )
      end

      return fail_with(code: :validation_error, errors: source_record.errors.to_hash) unless source_record.save

      Success(source_record:, snapshot: nil, changed: source_record.previous_changes.key?("raw_payload"))
    rescue ActiveRecord::RecordNotUnique
      retry
    rescue KeyError => error
      fail_with(code: :validation_error, errors: { record: [ error.message ] })
    end
  end
end

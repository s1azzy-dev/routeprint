require "rails_helper"

RSpec.describe Imports::OurAirports::Airports::Processor, type: :interactor do
  let!(:run) { create(:imports_run, status: "running") }
  let!(:item) { create(:imports_run_item, run:, status: "running") }
  let!(:country) { create(:country, code: "GB", name: "United Kingdom", continent_code: "EU") }
  let!(:artifact) do
    Imports::CaptureArtifact.call(
      input: {
        run:,
        run_item: item,
        io: StringIO.new("fixture"),
        filename: "airports.csv",
        content_type: "text/csv",
        kind: "source_dump"
      }
    ).value!.fetch(:artifact)
  end
  let(:rows) do
    [
      { row_number: 2, raw_payload: { "id" => "1" } },
      { row_number: 3, raw_payload: { "id" => "2" } }
    ]
  end
  let(:normalized_payload) do
    {
      "name" => "Example Airport",
      "kind" => "airport",
      "airport_type" => "small_airport",
      "operational_status" => "active",
      "latitude" => 51.0,
      "longitude" => 0.0,
      "country_code" => "GB",
      "region_code" => "GB-ENG",
      "continent_code" => "EU",
      "iata_code" => "EXM",
      "icao_code" => "EXMP"
    }
  end
  let(:parser) { parser_for(rows) }
  let(:normalizer) { normalizer_for(normalized_payload) }

  it "counts unsupported facilities and unlinked closed rows without creating historical airports" do
    raw = { "id" => "1", "name" => "Example", "type" => "small_airport", "iso_country" => "GB", "latitude_deg" => "51", "longitude_deg" => "0" }
    rows = [ raw, { "id" => "6523", "type" => "heliport" }, raw.merge("id" => "6541", "type" => "closed") ]
    parsed = rows.map.with_index { |payload, i| { row_number: i + 2, raw_payload: payload } }
    result = described_class.call(input: { run:, item: }, parser: parser_for(parsed))
    expect(result.value![:stats]).to include("excluded_count" => 2, "processed_count" => 1)
    expect(Airport.count).to eq(1)
  end

  it "updates an already linked closed airport and retains the source identity" do
    existing = create(:imports_source_record, source: run.source, external_uid: "6541")
    airport = create(:airport)
    create(:imports_airport_source_link, source_record: existing, airport:)
    raw = { "id" => "6541", "name" => "Historic", "type" => "closed", "iso_country" => "GB", "latitude_deg" => "51",
            "longitude_deg" => "0", "time_zone" => "Europe/London" }
    parsed = [ { row_number: 2, raw_payload: raw } ]
    expect(described_class.call(input: { run:, item: }, parser: parser_for(parsed))).to be_success
    expect(airport.reload.operational_status).to eq("closed")
    expect(airport.place).to have_attributes(time_zone: "Europe/London", time_zone_source: "ourairports")
    expect(Airport.count).to eq(1)
  end

  it "rejects duplicate provider IDs before applying or reconciling" do
    parsed = [ rows.first, rows.first.merge(row_number: 3) ]
    result = described_class.call(input: { run:, item: }, parser: parser_for(parsed))
    expect(result.failure).to include(code: :duplicate_external_uid, errors: { row_number: [ 3 ] })
    expect(run.source_records.reload).to be_empty
  end

  it "stops on a dirty row after persisting the complete raw stage" do
    result = described_class.call(input: { run:, item: }, parser:, normalizer:)

    expect(result).to be_failure
    expect(result.failure.fetch(:code)).to eq(:unsupported_facility_type)
    expect([ Place.count, Airport.count ]).to eq([ 0, 0 ])
    expect([ Imports::SourceRecord.count, Imports::SourceRecord.where(status: "staged").count ]).to eq([ 2, 2 ])
  end

  private

  def parser_for(parser_rows)
    Class.new { define_singleton_method(:call) { |_io| parser_rows } }
  end

  def normalizer_for(valid_payload)
    success = ->(**value) { Dry::Monads::Success(value) }
    failure = ->(**value) { Dry::Monads::Failure(value) }
    Class.new do
      define_singleton_method(:call) do |row|
        row.fetch("id") == "1" ? success.call(external_uid: "1", record_kind: "airport", normalized_payload: valid_payload) : failure.call(code: :unsupported_facility_type, errors: { type: [ "heliport" ] })
      end
    end
  end
end

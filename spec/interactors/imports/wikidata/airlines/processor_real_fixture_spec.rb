require "rails_helper"

RSpec.describe Imports::Wikidata::Airlines::Processor, type: :interactor do
  subject(:result) { Imports::SourceProcessor.call(input: { run:, item: }) }

  let!(:source) do
    create(:imports_source, key: "wikidata_airlines", provider_key: "wikidata", dataset_key: "airlines", target_kind: "airline", fetch_mode: "api", license_key: "cc0")
  end
  let!(:run) { create(:imports_run, source:, status: "running", mode: "full", params: run_params) }
  let!(:item) { create(:imports_run_item, run:, status: "running", item_kind: "catalog", params: run_params) }
  let(:run_params) do
    {
      "endpoint_url" => "https://query.wikidata.org/sparql",
      "page_size" => 250,
      "max_pages" => 40,
      "query_version" => "1",
      "parser_version" => "1",
      "query_sha256" => query_sha256
    }
  end
  let(:fixture_document) { JSON.parse(Rails.root.join("spec/fixtures/imports/wikidata_airlines_v1.json").read) }
  let(:query_sha256) { Digest::SHA256.file(Rails.root.join("config/imports/wikidata_airlines_v1.sparql")).hexdigest }

  before do
    create(:country, code: "US")
    create(:country, code: "MM")
    create(:country, code: "IT")
  end

  it "processes a valid bounded page through parser, persistence, and canonical apply" do
    http = instance_double(Net::HTTP)
    response = Net::HTTPOK.new("1.1", "200", "OK")
    allow(Net::HTTP).to receive(:start).and_yield(http)
    allow(http).to receive(:request).and_yield(response)
    allow(response).to receive(:read_body).and_yield(valid_document.to_json)

    expect { result }.to change(Airline, :count).by(4)
      .and change(Imports::SourceRecord, :count).by(4)
      .and change(Imports::AirlineSourceLink, :count).by(4)

    expect(result.value!.fetch(:stats)).to include("processed_count" => 4, "succeeded_count" => 4, "issue_count" => 1)
    expect(run.issues.sole).to have_attributes(stage: "match", code: "designator_collision", severity: "warning")
    expect(Airline.find_by!(name: "Union of Burma Airways")).to have_attributes(review_status: "approved", operational_status: "inactive")
    expect(Airline.find_by!(name: "Myanmar National Airlines").designators.pluck(:code)).to contain_exactly("UB", "UBA")
  end

  context "with a catalog namesake" do
    let!(:existing) { create(:airline, :approved, name: "TRADEWINDS airlines") }

    before { capture_page(run:, item:, document: valid_document) }

    it "keeps the unlinked QID unresolved and applies the other records" do
      expect(result.value![:stats]).to include("processed_count" => 3, "excluded_count" => 1)
      record = source.source_records.find_by!(external_uid: "Q100153989")
      expect(record).to be_status_unresolved
      expect(record.issues.sole).to have_attributes(code: "ambiguous_airline_match", stage: "match")
      expect(record.airline_source_link).to be_nil
      expect(existing.reload.name).to eq("TRADEWINDS airlines")
      expect(Imports::AirlineSourceLink.count).to eq(3)
    end
  end

  context "when a short final page overlaps the previous page" do
    before do
      set_page_bounds(page_size: 2, max_pages: 3)
      capture_page(run:, item:, document: document_for("Q100153989", "Q101208211"))
      capture_page(run:, item:, document: document_for("Q101208211"), page_number: 2, after_qid: "Q101208211")
    end

    it "rejects the snapshot before staging or publishing" do
      expect(result.failure[:code]).to eq(:non_advancing_page_cursor)
      expect(Imports::SourceRecord).not_to exist
      expect(Airline).not_to exist
    end
  end

  context "when a previous complete snapshot was larger" do
    before do
      create(:imports_run, source:, mode: "full", status: "succeeded", stats: { "processed_count" => 6 })
      capture_page(run:, item:, document: fixture_document)
    end

    it "retains raw evidence and rolls back canonical writes and reconciliation" do
      expect(result.failure[:code]).to eq(:incomplete_snapshot)
      expect(source.source_records.count).to eq(5)
      expect(Airline).not_to exist
      expect(Imports::AirlineSourceLink).not_to exist
      expect(Imports::RecordSnapshot).not_to exist
    end
  end

  context "when a linked QID supplies a reversed designator interval" do
    let!(:airline) { create(:airline, :approved, name: "Original") }
    let!(:record) { create(:imports_source_record, source:, record_kind: "airline", external_uid: "Q1156345", status: "applied") }

    before do
      create(:imports_airline_source_link, source_record: record, airline:)
      document = valid_document.deep_dup
      binding = document.fetch("results").fetch("bindings").find { |entry| entry.key?("start") && entry.key?("end") }
      binding.fetch("startPrecision")["value"] = "11"
      binding.fetch("start")["value"] = "2020-01-01T00:00:00Z"
      capture_page(run:, item:, document:)
    end

    it "preserves the canonical airline and link while quarantining the new evidence" do
      expect(result.value![:stats]).to include("processed_count" => 3, "excluded_count" => 1)
      expect(record.reload).to be_status_unresolved
      expect(record.issues.sole.code).to eq("invalid_designator")
      expect(record.airline_source_link.airline).to eq(airline)
      expect(airline.reload.name).to eq("Original")
      expect(airline.designators).to be_empty
    end
  end

  it "quarantines missing labels without dropping valid records" do
    capture_page(run:, item:, document: fixture_document)
    expect(result.value![:stats]).to include("processed_count" => 4, "excluded_count" => 1)
    record = source.source_records.find_by!(external_uid: "Q102428077")
    expect(record).to be_status_unresolved
    expect(record.issues.sole).to have_attributes(stage: "normalize", code: "missing_name")
    expect(record.airline_source_link).to be_nil
    expect(Airline.count).to eq(4)
  end

  context "when two incoming QIDs have the same normalized name" do
    let(:document) do
      valid_document.deep_dup.tap do |page|
        page.fetch("results").fetch("bindings").each do |binding|
          case binding.dig("name", "value")
          when "Union of Burma Airways" then binding["name"]["value"] = "Shared Air"
          when "Myanmar National Airlines" then binding["name"]["value"] = "SHARED   Air"
          end
        end
      end
    end

    before { capture_page(run:, item:, document:) }

    it "quarantines both unlinked namesakes" do
      expect(result.value![:stats]).to include("processed_count" => 2, "excluded_count" => 2)
      expect(Airline.where(normalized_name: "shared air")).not_to exist
      expect(run.issues.where(code: "ambiguous_airline_match").count).to eq(2)
    end

    context "when one QID already has an established link" do
      let!(:airline) { create(:airline, :approved, name: "Original") }
      let!(:record) { create(:imports_source_record, source:, record_kind: "airline", external_uid: "Q101208211", status: "applied") }

      before { create(:imports_airline_source_link, source_record: record, airline:) }

      it "updates the linked airline and leaves the new namesake unresolved" do
        expect(result.value![:stats]).to include("processed_count" => 3, "excluded_count" => 1)
        expect(Airline.where(normalized_name: "shared air").sole).to eq(airline)
        expect(source.source_records.status_unresolved.sole.external_uid).to eq("Q101208285")
      end
    end
  end

  context "with an invalid ICAO designator" do
    before do
      document = valid_document.deep_dup
      binding = document.fetch("results").fetch("bindings").find { |entry| entry.dig("rowKind", "value") == "icao_designator" }
      binding.fetch("value")["value"] = "KG"
      capture_page(run:, item:, document:)
    end

    it "retains the evidence without publishing the carrier" do
      expect(result.value![:stats]).to include("excluded_count" => 1)
      record = run.issues.find_by!(code: "invalid_designator").source_record
      expect(record).to be_status_unresolved
      expect(record.airline_source_link).to be_nil
    end
  end

  it "is idempotent across duplicate delivery and a successor full run" do
    capture_page(run:, item:, document: valid_document)
    expect(result).to be_success
    counts = [ Airline.count, AirlineDesignator.count, Imports::AirlineSourceLink.count, Imports::RecordSnapshot.count ]

    expect(described_class.call(input: { run:, item: })).to be_success
    expect([ Airline.count, AirlineDesignator.count, Imports::AirlineSourceLink.count, Imports::RecordSnapshot.count ]).to eq(counts)

    item.update!(status: "succeeded")
    run.update!(status: "succeeded")
    successor = create(:imports_run, source:, status: "running", mode: "full", params: run_params)
    successor_item = create(:imports_run_item, run: successor, status: "running", item_kind: "catalog", params: run_params)
    capture_page(run: successor, item: successor_item, document: valid_document)

    expect(described_class.call(input: { run: successor, item: successor_item })).to be_success
    expect([ Airline.count, AirlineDesignator.count, Imports::AirlineSourceLink.count, Imports::RecordSnapshot.count ]).to eq(counts)
  end

  it "lets a full retry successor safely reprocess a failed raw stage" do
    capture_page(run:, item:, document: document_for("Q102428077"))
    expect(result.failure[:code]).to eq(:incomplete_snapshot)
    expect(Airline).not_to exist
    expect(run.issues.sole.code).to eq("missing_name")
    successor, successor_item = successor_run(prior_status: "failed")
    capture_page(run: successor, item: successor_item, document: valid_document)

    successor_result = described_class.call(input: { run: successor, item: successor_item })
    expect(successor_result).to be_success
    expect(successor.retry_of_run).to eq(run)
    expect(Airline.count).to eq(4)
  end

  context "when the provider changes only the order of evidence" do
    before { capture_page(run:, item:, document: valid_document) }

    it "reuses snapshots without losing evidence" do
      expect(result).to be_success
      successor, successor_item = successor_run
      reordered = valid_document.deep_dup
      reordered.fetch("results").fetch("bindings").reverse!
      capture_page(run: successor, item: successor_item, document: reordered)

      expect(described_class.call(input: { run: successor, item: successor_item })).to be_success
      expect(Imports::RecordSnapshot.count).to eq(4)
      expect(Airline.find_by!(name: "Myanmar National Airlines").designators.pluck(:code)).to contain_exactly("UB", "UBA")
    end
  end

  it "records a changed snapshot and updates only the linked airline" do
    capture_page(run:, item:, document: valid_document)
    expect(result).to be_success
    original = Airline.find_by!(name: "Tradewinds Airlines")
    successor, successor_item = successor_run
    capture_page(run: successor, item: successor_item, document: changed_name_document)

    airline_count = Airline.count
    expect do
      expect(described_class.call(input: { run: successor, item: successor_item })).to be_success
    end.to change(Imports::RecordSnapshot, :count).by(1)
    expect(Airline.count).to eq(airline_count)
    expect(original.reload.name).to eq("Tradewinds Airlines Updated")
  end

  it "marks an absent linked QID missing upstream without deleting its airline" do
    absent_airline = create(:airline, :approved, name: "Absent Air")
    absent_record = create(:imports_source_record, source:, record_kind: "airline", external_uid: "Q999", status: "applied")
    create(:imports_airline_source_link, source_record: absent_record, airline: absent_airline)
    capture_page(run:, item:, document: valid_document)

    expect(result).to be_success
    expect(absent_record.reload).to be_status_missing_upstream
    expect(absent_airline.reload).to be_present
  end

  it "advances a QID cursor and stops after an empty page" do
    set_page_bounds(page_size: 1, max_pages: 3)
    capture_page(run:, item:, document: document_for("Q100153989"), page_number: 1)
    capture_page(run:, item:, document: empty_document, page_number: 2, after_qid: "Q100153989")

    expect(result).to be_success
    expect(result.value!.fetch(:stats)).to include("processed_count" => 1)
    expect(Airline.find_by!(name: "Tradewinds Airlines")).to be_present
  end

  it "rejects a non-advancing cursor before raw or canonical persistence" do
    set_page_bounds(page_size: 1, max_pages: 3)
    page = document_for("Q100153989")
    capture_page(run:, item:, document: page, page_number: 1)
    capture_page(run:, item:, document: page, page_number: 2, after_qid: "Q100153989")

    expect(result).to be_failure
    expect(result.failure.fetch(:code)).to eq(:non_advancing_page_cursor)
    expect(Imports::SourceRecord).not_to exist
    expect(Airline).not_to exist
  end

  it "fails closed when every allowed page is full" do
    set_page_bounds(page_size: 1, max_pages: 1)
    capture_page(run:, item:, document: document_for("Q100153989"), page_number: 1)

    expect(result).to be_failure
    expect(result.failure.fetch(:code)).to eq(:source_page_limit_exceeded)
    expect(Imports::SourceRecord).not_to exist
  end

  private

  def valid_document
    @valid_document ||= fixture_document.deep_dup.tap do |document|
      document.fetch("results").fetch("bindings").reject! do |binding|
        binding.dig("airline", "value").end_with?("Q102428077")
      end
    end
  end

  def document_for(*qids)
    fixture_document.deep_dup.tap do |document|
      document.fetch("results").fetch("bindings").select! do |binding|
        qids.any? { |qid| binding.dig("airline", "value").end_with?(qid) }
      end
    end
  end

  def empty_document
    fixture_document.deep_dup.tap { |document| document.fetch("results")["bindings"] = [] }
  end

  def changed_name_document
    valid_document.deep_dup.tap do |document|
      document.fetch("results").fetch("bindings").each do |binding|
        binding.fetch("name")["value"] = "Tradewinds Airlines Updated" if binding.dig("airline", "value").end_with?("Q100153989")
      end
    end
  end

  def set_page_bounds(page_size:, max_pages:)
    params = run_params.merge("page_size" => page_size, "max_pages" => max_pages)
    run.update!(params:)
    item.update!(params:)
  end

  def successor_run(prior_status: "succeeded")
    item.update!(status: prior_status)
    run.update!(status: prior_status)
    successor = create(:imports_run, source:, retry_of_run: (run if prior_status == "failed"), status: "running", mode: "full", params: run_params)
    successor_item = create(:imports_run_item, run: successor, status: "running", item_kind: "catalog", params: run_params)
    [ successor, successor_item ]
  end

  def capture_page(run:, item:, document:, page_number: 1, after_qid: nil)
    Imports::CaptureArtifact.call(
      input: {
        run:,
        run_item: item,
        io: StringIO.new(JSON.generate(document)),
        filename: format("wikidata-airlines-page-%04d.json", page_number),
        content_type: "application/sparql-results+json",
        kind: "source_dump",
        source_url: "https://query.wikidata.org/sparql",
        metadata: {
          "provider" => "wikidata", "dataset" => "airlines", "page_number" => page_number,
          "after_qid" => after_qid, "query_version" => "1", "query_sha256" => query_sha256
        }
      }
    ).value!.fetch(:artifact)
  end
end

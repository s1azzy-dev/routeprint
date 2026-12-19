require "rails_helper"

RSpec.describe Imports::OurAirports::Airports::Download, type: :interactor do
  let!(:run) { create(:imports_run, status: "running") }
  let!(:item) { create(:imports_run_item, run:, status: "running") }
  let(:source_url) { "https://ourairports.com/data/airports.csv" }
  let(:body) { "id,name\n1,Test Airport\n" }
  let(:response) { Net::HTTPOK.new("1.1", "200", "OK") }
  let(:http) { instance_double(Net::HTTP) }
  let(:capture_artifact) { class_double(Imports::CaptureArtifact, call: Dry::Monads::Success(artifact: :artifact)) }

  before do
    allow(http).to receive(:request).and_yield(response)
    allow(response).to receive(:read_body).and_yield(body)
    allow(Net::HTTP).to receive(:start).and_yield(http)
  end

  it "allows only the airport file in the official GitHub mirror" do
    url = "https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/airports.csv"
    expect(described_class.call(input: { run:, item:, source_url: url }, capture_artifact:)).to be_success
    expect(described_class.call(input: { run:, item:, source_url: url.sub("main", "fork") }, capture_artifact:)).to be_failure
  end

  it "stops reading at the first oversized chunk" do
    stub_const("Imports::OurAirports::Airports::Download::MAX_BYTES", 4)
    allow(response).to receive(:read_body) do |&read|
      read.call("1234")
      read.call("5")
      raise "read past limit"
    end
    result = described_class.call(input: { run:, item:, source_url: }, capture_artifact:)
    expect(result.failure.fetch(:code)).to eq(:source_artifact_too_large)
    expect(capture_artifact).not_to have_received(:call)
  end

  it "rejects partial HTTP responses without reading them" do
    partial = Net::HTTPPartialContent.new("1.1", "206", "Partial Content")
    allow(http).to receive(:request).and_yield(partial)
    result = described_class.call(input: { run:, item:, source_url: }, capture_artifact:)
    expect(result.failure[:code]).to eq(:source_download_failed)
    expect(capture_artifact).not_to have_received(:call)
  end

  it "downloads the response and delegates artifact persistence" do
    result = described_class.call(input: { run:, item:, source_url: }, capture_artifact:)

    expect(result).to be_success
    expect(capture_artifact).to have_received(:call).with(input: hash_including(run:, run_item: item, source_url:))
  end

  it "rejects a non-HTTPS source URL before opening a connection" do
    result = described_class.call(input: { run:, item:, source_url: "http://ourairports.com/data/airports.csv" }, capture_artifact:)

    expect(result).to be_failure
    expect(result.failure.fetch(:code)).to eq(:invalid_source_url)
    expect(Net::HTTP).not_to have_received(:start)
  end
end

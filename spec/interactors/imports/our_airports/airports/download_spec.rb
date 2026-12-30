require "rails_helper"

RSpec.describe Imports::OurAirports::Airports::Download, type: :interactor do
  let!(:run) { create(:imports_run, status: "running") }
  let!(:item) { create(:imports_run_item, run:, status: "running") }
  let(:source_url) { "https://ourairports.com/data/airports.csv" }
  let(:body) { "id,name\n1,Test Airport\n" }
  let(:response) { Net::HTTPOK.new("1.1", "200", "OK") }
  let(:http) { instance_double(Net::HTTP) }

  before do
    allow(http).to receive(:request).and_yield(response)
    allow(response).to receive(:read_body).and_yield(body)
    allow(Net::HTTP).to receive(:start).and_yield(http)
  end

  it "allows only the airport file in the official GitHub mirror" do
    url = "https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/airports.csv"
    expect(described_class.call(input: { run:, item:, source_url: url })).to be_success
    artifact = item.artifacts.sole
    expect(artifact.source_url).to eq(url)
    expect(artifact.file.download).to eq(body)
    expect(described_class.call(input: { run:, item:, source_url: url.sub("main", "fork") })).to be_failure
  end

  it "stops reading at the first oversized chunk" do
    stub_const("Imports::OurAirports::Airports::Download::MAX_BYTES", 4)
    allow(response).to receive(:read_body) do |&read|
      read.call("1234")
      read.call("5")
      raise "read past limit"
    end
    result = described_class.call(input: { run:, item:, source_url: })
    expect(result.failure.fetch(:code)).to eq(:source_artifact_too_large)
    expect(item.artifacts).to be_empty
  end

  it "rejects partial HTTP responses without reading them" do
    partial = Net::HTTPPartialContent.new("1.1", "206", "Partial Content")
    allow(http).to receive(:request).and_yield(partial)
    result = described_class.call(input: { run:, item:, source_url: })
    expect(result.failure[:code]).to eq(:source_download_failed)
    expect(item.artifacts).to be_empty
  end

  it "rejects a non-HTTPS source URL before opening a connection" do
    result = described_class.call(input: { run:, item:, source_url: "http://ourairports.com/data/airports.csv" })

    expect(result).to be_failure
    expect(result.failure.fetch(:code)).to eq(:invalid_source_url)
    expect(Net::HTTP).not_to have_received(:start)
  end
end

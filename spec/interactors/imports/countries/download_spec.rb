require "rails_helper"

RSpec.describe Imports::Countries::Download do
  let(:run) { create(:imports_run) }
  let(:item) { create(:imports_run_item, run:) }
  let(:url) { "https://raw.githubusercontent.com/davidmegginson/ourairports-data/main/countries.csv" }
  let(:input) do
    { run:, item:, provider_key: "ourairports", dataset_key: "countries", artifact_key: "ourairports_countries",
      filename: "countries.csv", content_type: "text/csv", source_url: url }
  end

  it "round trips UTF-8 bytes through a private captured file" do
    body = "id,code,name,continent\n1,UA,Україна,EU\n"
    allow(Imports::BoundedDownload).to receive(:call).and_return(Dry::Monads::Success(body.b))
    artifact = described_class.call(input:).value!.fetch(:artifact)
    rows = Imports::OurAirports::Countries::Parser.call(StringIO.new(artifact.file.download))
    expect(rows.first[:raw_payload]["name"]).to eq("Україна")
    expect(artifact.file.download).to eq(body.b)
  end

  it "rejects other repositories and malformed addresses before downloading" do
    allow(Imports::BoundedDownload).to receive(:call)
    [ url.sub("davidmegginson", "another"), "invalid address" ].each do |source_url|
      expect(described_class.call(input: input.merge(source_url:)).failure[:code]).to eq(:invalid_source_url)
    end
    expect(Imports::BoundedDownload).not_to have_received(:call)
  end
end

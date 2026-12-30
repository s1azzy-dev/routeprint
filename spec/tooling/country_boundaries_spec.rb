require "rails_helper"
require_relative "../../script/country_boundaries"

RSpec.describe CountryBoundaries do
  describe "the published asset" do
    subject(:features) { JSON.parse(data).fetch("features") }

    let(:data) { Rails.root.join("app/frontend/data/countries.geojson").read }

    it "covers each catalog code once" do
      expect(features.map { |feature| feature.dig("properties", "countryCode") }).to eq(described_class::CODES.sort)
    end

    it "reserves null geometry for the unknown territory" do
      unmapped = features.reject { |feature| feature["geometry"] }
      expect(unmapped.sole.dig("properties", "countryCode")).to eq("ZZ")
    end

    it "provides nonempty multipolygons for mapped territories" do
      features.filter_map { |feature| feature["geometry"] }.each do |geometry|
        expect(geometry.fetch("type")).to eq("MultiPolygon")
        expect(geometry.fetch("coordinates")).not_to be_empty
      end
    end

    it "fits within the delivery budget" do
      expect(Zlib.gzip(data).bytesize).to be < 1.megabyte
    end
  end

  describe ".generate" do
    subject(:generate) { described_class.generate(units, []) }

    let(:units) { [] }

    it "rejects absent units" do
      expect { generate }.to raise_error(ArgumentError, /missing/)
    end

    context "with duplicate units" do
      let(:feature) { { "properties" => { "GU_A3" => "KOS", "ISO_A2_EH" => "XK" } } }
      let(:units) { [ feature, feature ] }

      it "rejects duplicate units" do
        expect { generate }.to raise_error(ArgumentError, /duplicate/)
      end
    end
  end
end

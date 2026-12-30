require "rails_helper"
require_relative "../../script/country_boundaries"

RSpec.describe CountryBoundaries do
  it "covers every catalog code once within the delivery budget" do
    data = Rails.root.join("app/frontend/data/countries.geojson").read
    features = JSON.parse(data).fetch("features")
    expect(features.map { |feature| feature.dig("properties", "countryCode") }).to eq(described_class::CODES.sort)
    expect(features.reject { |feature| feature["geometry"] }.map { |f| f.dig("properties", "countryCode") }).to eq([ "ZZ" ])
    features.filter_map { |feature| feature["geometry"] }.each do |geometry|
      expect(geometry.fetch("type")).to eq("MultiPolygon")
      expect(geometry.fetch("coordinates")).not_to be_empty
    end
    expect(Zlib.gzip(data).bytesize).to be < 1.megabyte
  end

  it "rejects absent and duplicate units" do
    expect { described_class.generate([], []) }.to raise_error(ArgumentError, /missing/)
    feature = { "properties" => { "GU_A3" => "KOS", "ISO_A2_EH" => "XK" } }
    expect { described_class.generate([ feature, feature ], []) }.to raise_error(ArgumentError, /duplicate/)
  end
end

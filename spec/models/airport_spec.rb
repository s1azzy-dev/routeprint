require "rails_helper"

RSpec.describe Airport, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:place) }
  end

  describe "validations" do
    subject(:airport) { build(:airport) }

    it { is_expected.to validate_presence_of(:operational_status) }
    it { is_expected.to allow_value("unknown").for(:operational_status) }
    it { is_expected.not_to allow_value("deleted").for(:operational_status) }
    it { is_expected.to allow_value(nil).for(:iata_code) }
    it { is_expected.to allow_value(nil).for(:icao_code) }
  end

  it "normalizes public codes to uppercase" do
    airport = build(:airport, iata_code: "lhr", icao_code: "egll")

    airport.validate

    expect(airport.iata_code).to eq("LHR")
    expect(airport.icao_code).to eq("EGLL")
  end

  it "rejects malformed public codes" do
    airport = build(:airport, iata_code: "12A", icao_code: "B4D")

    expect(airport).not_to be_valid
    expect(airport.errors[:iata_code]).to be_present
    expect(airport.errors[:icao_code]).to be_present
  end

  it "retains both airports when a closed airport shares current codes" do
    current = create(:airport, iata_code: "LHR", icao_code: "EGLL")
    historical = create(:airport, operational_status: "closed", iata_code: "lhr", icao_code: "egll")

    expect(described_class.where(iata_code: "LHR", icao_code: "EGLL")).to contain_exactly(current, historical)
  end
end

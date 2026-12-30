require "rails_helper"

RSpec.describe Imports::OurAirports::Airports::Processor, type: :interactor do
  include_context "with Solid Queue"

  it "imports a downloaded airport file through the queued job and source dispatcher" do
    create(:country, code: "SB", name: "Solomon Islands", continent_code: "OC")
    item = create(:imports_run_item, params: { "source_url" => "https://ourairports.com/data/airports.csv" })
    file = Rails.root.join("spec/fixtures/imports/ourairports_airports.csv").binread
    stub_airport_download(file)

    expect { perform_import(item) }.to change(Place, :count).by(9)
      .and change(Airport, :count).by(9)
      .and change(Imports::SourceRecord, :count).by(9)
      .and change(Imports::AirportSourceLink, :count).by(9)

    expect(item.reload.status).to eq("succeeded")
    expect(item.stats).to include("processed_count" => 9, "succeeded_count" => 9, "issue_count" => 0)
    expect(item.artifacts.sole.file.download).to eq(file)
    expect_real_airport
  end

  private

  def expect_real_airport
    airport = Airport.find_by!(iata_code: "HIR")
    expect(airport).to have_attributes(icao_code: "AGGH", operational_status: "active")
    expect(airport.place).to have_attributes(
      name: "Honiara International Airport",
      country_code: "SB",
      region_code: "SB-GU",
      municipality_name: "Honiara"
    )
    expect(airport.place.location.longitude).to be_within(0.000001).of(160.054993)
    expect(airport.place.location.latitude).to be_within(0.000001).of(-9.428)
    expect(Imports::SourceRecord.find_by!(external_uid: "3").airport_source_link.airport).to eq(airport)
  end

  def stub_airport_download(file)
    http = instance_double(Net::HTTP)
    response = Net::HTTPOK.new("1.1", "200", "OK")
    allow(Net::HTTP).to receive(:start).and_yield(http)
    allow(http).to receive(:request).and_yield(response)
    allow(response).to receive(:read_body).and_yield(file)
  end

  def perform_import(item)
    Imports::RunItemJob.perform_later(item.id)
    perform_queued_job("imports")
  end
end

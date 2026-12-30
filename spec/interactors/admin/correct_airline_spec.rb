require "rails_helper"

RSpec.describe Admin::CorrectAirline, type: :interactor do
  subject(:result) { described_class.call(input: { airline:, name: "New name", operational_status: "active" }) }

  let(:airline) { create(:airline, name: "Original") }

  it "corrects a pending airline" do
    expect(result).to be_success
    expect(airline.reload).to have_attributes(name: "New name", operational_status: "active")
  end

  context "when another administrator has already rejected the candidate" do
    before { Airline.find(airline.id).update!(review_status: "rejected") }

    it "rejects stale corrections without changing the carrier" do
      expect(result.failure[:code]).to eq(:invalid_review_status)
      expect(airline.reload).to have_attributes(name: "Original", review_status: "rejected", operational_status: "unknown")
    end
  end
end

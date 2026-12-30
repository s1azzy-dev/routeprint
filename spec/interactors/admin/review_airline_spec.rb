require "rails_helper"

RSpec.describe Admin::ReviewAirline, type: :interactor do
  subject(:result) { described_class.call(input: { actor:, airline:, decision: "merge", target_id: target.id }) }

  let(:actor) { create(:user, role: "admin") }
  let(:airline) { create(:airline) }
  let(:target) { create(:airline, :approved) }
  let(:detail) { create(:travel_segment).flight_detail }

  before { detail.update!(marketing_airline: airline, operating_airline: airline) }

  context "when the final review cannot be persisted" do
    before { allow(airline).to receive(:update).and_return(false) }

    it "rolls back both carrier links and the review" do
      expect(result.failure[:code]).to eq(:validation_error)
      expect(airline.reload.review_status).to eq("pending")
      expect(detail.reload).to have_attributes(marketing_airline: airline, operating_airline: airline)
    end
  end

  context "when another administrator has already approved the candidate" do
    before { Airline.find(airline.id).update!(review_status: "approved") }

    it "rechecks the locked state before moving references" do
      expect(result.failure[:code]).to eq(:invalid_review_status)
      expect(airline.reload.review_status).to eq("approved")
      expect(detail.reload).to have_attributes(marketing_airline: airline, operating_airline: airline)
    end
  end
end

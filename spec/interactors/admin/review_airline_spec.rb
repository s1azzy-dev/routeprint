require "rails_helper"

RSpec.describe Admin::ReviewAirline do
  it "rolls back both carrier links if the final review cannot be persisted" do
    actor = create(:user, role: "admin")
    airline = create(:airline)
    target = create(:airline, :approved)
    detail = create(:travel_segment).flight_detail
    detail.update!(marketing_airline: airline, operating_airline: airline)
    allow(airline).to receive(:update!).and_raise(ActiveRecord::RecordInvalid.new(airline))
    result = described_class.call(input: { actor:, airline:, decision: "merge", target_id: target.id })
    expect(result).to be_failure
    expect(airline.reload.review_status).to eq("pending")
    expect(detail.reload).to have_attributes(marketing_airline: airline, operating_airline: airline)
  end
end

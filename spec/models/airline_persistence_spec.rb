require "rails_helper"

RSpec.describe "Airline catalog persistence", type: :model do
  it "releases the submission fingerprint after review" do
    pending = create(:airline, pending_fingerprint: "same-submission")
    duplicate = pending.dup
    expect do
      Airline.transaction(requires_new: true) { duplicate.save!(validate: false) }
    end.to raise_error(ActiveRecord::RecordNotUnique)

    reviewed_at = Time.zone.parse("2026-03-01 01:00:00 +05:00")
    pending.update!(review_status: "approved", reviewed_at: reviewed_at)
    expect(pending.reload.reviewed_at).to eq(reviewed_at)
    replacement = create(:airline, pending_fingerprint: pending.pending_fingerprint)
    expect(Airline.where(review_status: "pending", pending_fingerprint: pending.pending_fingerprint)).to contain_exactly(replacement)
  end
end

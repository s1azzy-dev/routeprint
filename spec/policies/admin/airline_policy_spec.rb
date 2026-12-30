require "rails_helper"

RSpec.describe Admin::AirlinePolicy do
  it "restricts review to administrators and pending catalog entries" do
    admin = build(:user, role: "admin")
    pending = build(:airline)
    [ nil, build(:user) ].each do |actor|
      expect(described_class.new(actor, pending)).not_to be_index
      expect(described_class.new(actor, pending)).not_to be_update
    end
    expect(described_class.new(admin, pending)).to be_update
    expect(described_class.new(admin, build(:airline, :approved))).not_to be_update
    expect(described_class.new(admin, build(:airline, :system_placeholder))).not_to be_update
  end
end

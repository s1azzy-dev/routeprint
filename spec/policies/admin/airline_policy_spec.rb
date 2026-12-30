require "rails_helper"

RSpec.describe Admin::AirlinePolicy, type: :policy do
  subject(:policy) { described_class.new(user, airline) }

  let(:user) { build(:user, role: "admin") }
  let(:airline) { build(:airline) }

  it { is_expected.to be_index }
  it { is_expected.to be_update }

  context "with an approved airline" do
    let(:airline) { build(:airline, :approved) }

    it { is_expected.not_to be_update }
  end

  context "with the system airline" do
    let(:airline) { build(:airline, :system_placeholder) }

    it { is_expected.not_to be_update }
  end

  context "when the user is a member" do
    let(:user) { build(:user, role: "member") }

    it { is_expected.not_to be_index }
    it { is_expected.not_to be_update }
  end

  context "without a user" do
    let(:user) { nil }

    it { is_expected.not_to be_index }
    it { is_expected.not_to be_update }
  end
end

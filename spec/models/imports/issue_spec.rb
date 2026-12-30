require "rails_helper"

RSpec.describe Imports::Issue, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:run).class_name("Imports::Run") }
    it { is_expected.to belong_to(:run_item).class_name("Imports::RunItem").optional }
    it { is_expected.to belong_to(:source_record).class_name("Imports::SourceRecord").optional }
  end

  describe "validations" do
    subject(:issue) { build(:imports_issue) }

    it { is_expected.to allow_value("match").for(:stage) }
    it { is_expected.not_to allow_value("queued").for(:stage) }
    it { is_expected.to validate_presence_of(:code) }
    it { is_expected.to validate_presence_of(:message) }

    it "rejects unknown severity and resolution states" do
      expect { issue.severity = "unknown" }.to raise_error(ArgumentError)
      expect { issue.status = "unknown" }.to raise_error(ArgumentError)
    end
  end
end

require "rails_helper"

RSpec.describe Imports::Run, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:source).class_name("Imports::Source") }
    it { is_expected.to belong_to(:retry_of_run).class_name("Imports::Run").optional }
    it { is_expected.to belong_to(:initiated_by).class_name("User").optional }
    it { is_expected.to have_many(:items).class_name("Imports::RunItem").dependent(:restrict_with_exception) }
    it { is_expected.to have_many(:retry_runs).class_name("Imports::Run").dependent(:nullify) }
    it { is_expected.to have_many(:source_records).class_name("Imports::SourceRecord").dependent(:nullify) }
    it { is_expected.to have_many(:artifacts).class_name("Imports::Artifact").dependent(:restrict_with_exception) }
  end

  it "returns only queued and running runs across sources" do
    queued = create(:imports_run)
    running = create(:imports_run, source: create(:imports_source, key: "another_catalog"), status: "running")
    %w[succeeded partially_failed failed].each do |status|
      create(:imports_run, source: queued.source, status: status)
    end

    expect(described_class.active).to contain_exactly(queued, running)
  end

  it "rejects unsupported modes and statuses before scheduling work" do
    run = build(:imports_run)
    expect { run.mode = "unknown" }.to raise_error(ArgumentError)
    expect { run.status = "unknown" }.to raise_error(ArgumentError)
  end
end

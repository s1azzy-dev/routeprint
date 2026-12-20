require "rails_helper"

RSpec.describe Imports::FailStaleRunItems do
  subject(:result) { described_class.call(fail_stale_run_item: action) }

  let(:action) { class_double(Imports::FailStaleRunItem) }

  let(:ids) do
    Array.new(2) do
      source = create(:imports_source, key: SecureRandom.uuid)
      run = create(:imports_run, source:)
      create(:imports_run_item, run:, created_at: 3.hours.ago).id
    end
  end

  it "succeeds without invoking the action for an empty selection" do
    expect(result).to be_success
  end

  it "passes each eligible ID to the action" do
    ids
    allow(action).to receive(:call).and_return(Dry::Monads::Success())

    expect(result).to be_success
    ids.each { |id| expect(action).to have_received(:call).with(input: { run_item_id: id }).once }
  end

  it "stops on the first failure" do
    ids
    failure = Dry::Monads::Failure(code: :validation_error)
    allow(action).to receive(:call).and_return(failure)

    expect(result).to eq(failure)
    expect(action).to have_received(:call).once
  end
end

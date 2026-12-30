require "rails_helper"

RSpec.describe Imports::SourceProcessor, type: :interactor do
  it "rejects an unsupported catalog without applying an unrelated adapter" do
    source = create(:imports_source, key: "unsupported")
    run = create(:imports_run, source:, status: "running")
    item = create(:imports_run_item, run:, status: "running")

    result = described_class.call(input: { run:, item: })

    expect(result.failure.fetch(:code)).to eq(:source_processor_not_implemented)
    expect(source.source_records).to be_empty
    expect(item.artifacts).to be_empty
  end
end

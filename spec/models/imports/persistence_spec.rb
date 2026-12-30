require "rails_helper"

RSpec.describe "Import persistence", type: :model do
  it "rejects a repeated source key even for a different dataset" do
    source = create(:imports_source)
    expect_unique_violation(source.dup.tap { |copy| copy.dataset_key = "countries" })
  end

  it "scopes external identities to their source and record kind" do
    record = create(:imports_source_record)
    other = create(:imports_source, key: "another_catalog")
    create(:imports_source_record, source: other, external_uid: record.external_uid)
    create(:imports_source_record, source: record.source, record_kind: "country", external_uid: record.external_uid)

    expect_unique_violation(record.dup)
  end

  it "allows the same item key on later runs but rejects a duplicate within the run" do
    item = create(:imports_run_item)
    later = create(:imports_run, source: item.run.source, status: "succeeded")
    create(:imports_run_item, run: later, item_key: item.item_key)

    expect_unique_violation(item.dup)
  end

  it "allows another run only after the active run finishes" do
    run = create(:imports_run, status: "queued")
    other = build(:imports_run, source: run.source, status: "running")
    expect_unique_violation(other)

    run.update!(status: "running")
    expect_unique_violation(build(:imports_run, source: run.source, status: "queued"))

    run.update!(status: "failed")
    expect(create(:imports_run, source: run.source).reload.status).to eq("queued")
  end

  def expect_unique_violation(record)
    expect do
      record.class.transaction(requires_new: true) { record.save!(validate: false) }
    end.to raise_error(ActiveRecord::RecordNotUnique)
  end
end

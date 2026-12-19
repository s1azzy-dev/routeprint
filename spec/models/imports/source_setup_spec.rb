require "rails_helper"

RSpec.describe Imports::Source do
  it "bootstraps missing sources without replacing existing settings or links" do
    existing = create(:imports_source, enabled: false)
    run = create(:imports_run, source: existing)
    2.times { load Rails.root.join("db/seeds.rb") }

    expect(described_class.pluck(:key)).to include("country_catalog", "ourairports_airports", "wikidata_airlines")
    expect(existing.reload.enabled).to be(false)
    expect(run.reload.source_id).to eq(existing.id)
  end
end

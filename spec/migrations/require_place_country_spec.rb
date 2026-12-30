require "rails_helper"
require_relative "../../db/migrate/20261230110000_require_place_country"

RSpec.describe RequirePlaceCountry do
  subject(:migration) { described_class.new }

  let!(:place) { create(:place) }
  let(:connection) { ApplicationRecord.connection }

  before { migration.down }

  it "restores the original code on rollback" do
    expect(connection.select_value("SELECT country_code FROM places")).to eq(place.country.code)
  end

  context "with a resolvable legacy code" do
    before { connection.execute("UPDATE places SET country_id = NULL") }

    it "backfills the original country" do
      original_id = place.country_id
      migration.up
      expect(place.reload.country_id).to eq(original_id)
    end
  end

  context "with a conflicting legacy code" do
    before { connection.execute("UPDATE places SET country_code = 'FR'") }

    it "refuses to retire a code conflicting with the foreign key" do
      expect { migration.up }.to raise_error(ActiveRecord::MigrationError, /FR/)
      expect(connection.column_exists?(:places, :country_code)).to be(true)
    end
  end
end

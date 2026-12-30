require "rails_helper"
require_relative "../../db/migrate/20261230110000_require_place_country"

RSpec.describe RequirePlaceCountry do
  let(:migration) { described_class.new }
  let!(:place) { create(:place) }
  let(:connection) { ApplicationRecord.connection }

  it "restores codes on rollback and fills resolvable legacy links" do
    migration.down
    expect(connection.select_value("SELECT country_code FROM places")).to eq(place.country.code)
    connection.execute("UPDATE places SET country_id = NULL")
    migration.up
    expect(place.reload.country_id).to be_present
  end

  it "refuses to retire a code conflicting with the foreign key" do
    migration.down
    connection.execute("UPDATE places SET country_code = 'FR'")
    expect { migration.up }.to raise_error(ActiveRecord::MigrationError, /FR/)
    expect(connection.column_exists?(:places, :country_code)).to be(true)
  end
end

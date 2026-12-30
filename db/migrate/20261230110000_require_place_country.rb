class RequirePlaceCountry < ActiveRecord::Migration[8.1]
  def up
    execute "LOCK TABLE places IN ACCESS EXCLUSIVE MODE"
    execute <<~SQL
      UPDATE places p SET country_id = c.id
      FROM countries c WHERE p.country_id IS NULL AND p.country_code = c.code
    SQL
    unmatched = select_values(<<~SQL)
      SELECT DISTINCT p.country_code FROM places p
      LEFT JOIN countries c ON c.id = p.country_id
      WHERE c.code IS DISTINCT FROM p.country_code
    SQL
    raise ActiveRecord::MigrationError, "Refresh and audit country codes: #{unmatched.join(', ')}" if unmatched.any?

    execute "ALTER TABLE places ALTER COLUMN country_id SET NOT NULL, DROP COLUMN country_code"
  end

  def down
    execute "ALTER TABLE places ADD COLUMN country_code text"
    execute "UPDATE places p SET country_code = c.code FROM countries c WHERE c.id = p.country_id"
    execute "ALTER TABLE places ALTER COLUMN country_code SET NOT NULL, ALTER COLUMN country_id DROP NOT NULL"
    execute "CREATE INDEX index_places_on_country_code ON places (country_code)"
  end
end

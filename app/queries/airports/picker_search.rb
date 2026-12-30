module Airports
  # Prefix lookup uses expression indexes for names and public code indexes.
  class PickerSearch
    def self.call(query:, locale:)
      pattern = "#{Place.sanitize_sql_like(query.downcase)}%"
      names = PlaceName.where(locale:).where("lower(name) LIKE ?", pattern).select(:place_id)
      code = query.upcase
      codes = "#{Airport.sanitize_sql_like(code)}%"
      rank = Place.sanitize_sql_array([
        "CASE WHEN airports.iata_code = ? OR airports.icao_code = ? THEN 0 " \
        "WHEN airports.iata_code LIKE ? OR airports.icao_code LIKE ? THEN 1 ELSE 2 END", code, code, codes, codes
      ])
      base = Place.joins(:airport)
      base.where("lower(places.name) LIKE ?", pattern)
        .or(base.where(id: names)).or(base.where("airports.iata_code LIKE ? OR airports.icao_code LIKE ?", codes, codes))
        .includes(:airport, :place_names, :country).order(Arel.sql(rank), :name, :id).limit(20)
    end
  end
end

require "csv"
require "digest"
require "json"
require "zlib"

# Generate only from checksummed Natural Earth v5.1.2 admin-0 map units.
module CountryBoundaries
  ROOT = File.expand_path("..", __dir__)
  MEMBERSHIP = CSV.read("#{ROOT}/config/imports/boundary_membership.csv", headers: true).map { |r| r.values_at("id", "code") }.freeze
  CODES = MEMBERSHIP.map(&:last).freeze
  MEDIUM = "b8d421aca6e9e08e8cdf09cc26af111cc3e0deba4fe915611d58ade71e8a4db0"
  DETAIL = "57da82be755f4afccd8f3b14251bb2752f5df1395f47d2d86f817470c4a48862"
  SPECIAL = { "KOS" => "XK", "SOL" => "SO", "CYN" => "CY", "ALD" => "FI", "NSV" => "NO" }.freeze
  ISLANDS = %w[JQI DQI FQI HQI WQI MQI BQI LQI KQI].freeze
  EXTRA = ISLANDS.to_h { |key| [ key, "UM" ] }.merge("GIB" => "GI", "PFA" => "XP").freeze

  def self.load_units(path, digest)
    raise ArgumentError, "unexpected checksum for #{path}" unless Digest::SHA256.file(path).hexdigest == digest

    JSON.parse(File.read(path)).fetch("features")
  end

  def self.generate(medium, detail)
    units = (medium + detail.select { |f| EXTRA.key?(f.dig("properties", "GU_A3")) })
      .group_by { |feature| feature.fetch("properties").fetch("GU_A3") }
    raise ArgumentError, "duplicate map unit" unless units.values.all?(&:one?)
    raise ArgumentError, "missing explicit units" unless ((SPECIAL.keys + EXTRA.keys) - units.keys).empty?
    raise ArgumentError, "duplicate membership" unless CODES.uniq == CODES
    raise ArgumentError, "unknown ZZ identity" unless MEMBERSHIP.include?([ "302613", "ZZ" ])

    groups = Hash.new { |hash, key| hash[key] = [] }
    units.each do |unit, (feature)|
      next if unit == "KAS"

      code = EXTRA[unit] || SPECIAL[unit] || feature.dig("properties", "ISO_A2_EH")
      raise ArgumentError, "unexpected mapping #{unit} to #{code}" unless CODES.include?(code) && code != "ZZ"

      geometry = feature.fetch("geometry")
      polygons = geometry.fetch("coordinates")
      polygons = [ polygons ] if geometry.fetch("type") == "Polygon"
      groups[code].concat(polygons)
    end
    features = CODES.sort.map do |code|
      polygons = groups[code]
      raise ArgumentError, "missing boundary #{code}" if polygons.empty? && code != "ZZ"

      geometry = { type: "MultiPolygon", coordinates: polygons } unless code == "ZZ"
      { type: "Feature", properties: { countryCode: code }, geometry: }
    end
    JSON.generate(type: "FeatureCollection", features:) + "\n"
  end
end

if $PROGRAM_NAME == __FILE__
  catalog = CSV.read(ARGV.fetch(2), headers: true).map { |r| r.values_at("id", "code") }
  abort "Review OurAirports membership changes" unless catalog.sort == CountryBoundaries::MEMBERSHIP.sort
  data = CountryBoundaries.generate(
    CountryBoundaries.load_units(ARGV.fetch(0), CountryBoundaries::MEDIUM),
    CountryBoundaries.load_units(ARGV.fetch(1), CountryBoundaries::DETAIL)
  )
  abort "Boundary payload too large" if Zlib.gzip(data).bytesize >= 1_048_576
  File.write("app/frontend/data/countries.geojson", data)
  puts "#{CountryBoundaries::CODES.size} features, #{Zlib.gzip(data).bytesize} bytes gzip"
end

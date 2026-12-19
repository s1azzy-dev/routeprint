require "csv"

module Imports
  module OurAirports
    # Parses binary Active Storage CSV downloads as strict UTF-8.
    class CsvParser
      # @return [Array<Hash>] raw rows with their source positions
      def self.call(io)
        io.rewind if io.respond_to?(:rewind)
        io.set_encoding(Encoding::UTF_8)
        CSV.new(io, headers: true).each_with_index.map do |row, index|
          { row_number: index + 2, raw_payload: row.to_h.transform_keys(&:to_s) }
        end
      end
    end
  end
end

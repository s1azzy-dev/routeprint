module Airlines
  # Chooses the same dated carrier code for saved flights and picker options.
  module PreferredDesignator
    def self.call(airline, flight_date)
      date = flight_date || Date.current
      airline.designators.min_by do |designator|
        applicable = (!designator.valid_from || designator.valid_from <= date) &&
          (!designator.valid_until || designator.valid_until >= date)
        [ applicable ? 0 : 1, designator.system == "iata" ? 0 : 1, designator.code ]
      end&.code
    end
  end
end

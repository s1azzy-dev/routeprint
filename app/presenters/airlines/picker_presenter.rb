module Airlines
  class PickerPresenter
    def initialize(airline:, flight_date:, locale:)
      @airline = airline
      @flight_date = flight_date
      @locale = locale
    end

    def as_json(*)
      {
        id: airline.id,
        name: airline.name,
        preferredCode: PreferredDesignator.call(airline, flight_date),
        countryName: airline.country&.name_for(locale),
        inactive: airline.operational_status == "inactive",
        pending: airline.review_status == "pending"
      }
    end

    private

    attr_reader :airline, :flight_date, :locale
  end
end

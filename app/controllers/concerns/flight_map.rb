# Shared home page data for visits and recoverable flight entry errors.
module FlightMap
  private

  def flight_map_props(values: nil, failure: {})
    return { flightRoutes: [] } unless authenticated?

    scope = policy_scope(TravelSegment)
    props = { flightRoutes: Flights::RoutePairsQuery.call(scope:) }
    return props unless policy(TravelSegment).create?

    values ||= { creation_request_key: SecureRandom.uuid }
    props[:flightForm] = Flights::FormPresenter.new(locale: current_user.locale, values:, failure:).as_json
    props[:savedFlight] = saved_flight(scope) if flash[:created_flight_id] && failure.empty?
    props
  end

  def saved_flight(scope)
    flight = scope.find_by(id: flash[:created_flight_id])
    return unless flight

    {
      routeId: [ flight.departure_place_id, flight.arrival_place_id ].sort.join(":"),
      warnings: Flights::FlightPresenter.new(flight:, locale: current_user.locale).warnings
    }
  end
end

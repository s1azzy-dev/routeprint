class HomeController < ApplicationController
  include FlightMap

  def show
    no_store
    render inertia: "Home/Show", props: flight_map_props
  end
end

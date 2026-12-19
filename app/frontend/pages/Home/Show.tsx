import { useRef } from "react"
import { RouteMap } from "@/components/routeprint/route-map"
import { Toaster } from "@/components/ui/sonner"
import type { FlightRoute } from "@/lib/flight-route-geometry"
import type { FlightFormProps } from "../Flights/types"
import FlightEntryPanel from "./flight-entry-panel"

type HomeProps = {
  flightRoutes: FlightRoute[]
  flightForm?: FlightFormProps
  savedFlight?: { routeId: string; warnings: string[] }
}

export default function HomeShow({
  flightRoutes,
  flightForm,
  savedFlight,
}: HomeProps) {
  const panel = useRef<HTMLDivElement>(null)
  return (
    <main className="relative flex-1 overflow-hidden bg-background text-foreground">
      <div className="absolute inset-0">
        <RouteMap
          routes={flightRoutes}
          panel={panel}
          savedRouteId={savedFlight?.routeId}
        />
      </div>
      {flightForm && (
        <Toaster
          position="top-right"
          richColors
          offset={{ top: 80, right: 60 }}
          mobileOffset={{ top: 80, left: 52, right: 52 }}
          visibleToasts={1}
        />
      )}
      {flightForm && (
        <div
          ref={panel}
          className="absolute inset-x-3 bottom-10 z-10 md:inset-auto md:left-5 md:top-5 md:w-[22rem]"
        >
          <FlightEntryPanel
            key={flightForm.values.creation_request_key}
            form={flightForm}
            warnings={savedFlight?.warnings}
          />
        </div>
      )}
    </main>
  )
}

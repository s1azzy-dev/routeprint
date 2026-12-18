import { Badge } from "@/components/ui/badge"
import { ReferenceInput } from "@/components/routeprint/reference-input"
import type { AirportChoice, FlightCopy } from "./types"

type Props = {
  id: string
  value: AirportChoice | null
  onChange: (choice: AirportChoice | null) => void
  copy: FlightCopy
  searchUrl: string
  invalid?: boolean
}

export default function AirportPicker({ copy, ...props }: Props) {
  return (
    <ReferenceInput
      {...props}
      catalog="airports"
      copy={{
        placeholder: copy.search_label,
        select: copy.choose_airport,
        clear: copy.clear,
        loading: copy.searching,
        error: copy.search_error,
        empty: copy.no_results,
      }}
      label={(airport) =>
        [
          airport.iataCode || airport.icaoCode,
          airport.name,
          airport.countryCode,
          airport.closed && copy.closed,
        ]
          .filter(Boolean)
          .join(" · ")
      }
      option={(airport) => (
        <>
          <span className="min-w-0 flex-1">
            <span className="block font-medium">{airport.name}</span>
            <span className="block text-xs text-muted-foreground">
              {[airport.iataCode, airport.icaoCode, airport.countryCode]
                .filter(Boolean)
                .join(" · ")}
            </span>
          </span>
          {airport.closed && <Badge variant="secondary">{copy.closed}</Badge>}
        </>
      )}
    />
  )
}

import {
  useEffect,
  useEffectEvent,
  useMemo,
  useRef,
  type RefObject,
} from "react"
import * as maplibregl from "maplibre-gl"
import mapWorkerUrl from "maplibre-gl/dist/maplibre-gl-worker.mjs?url"
import "maplibre-gl/dist/maplibre-gl.css"

import {
  buildFlightRouteOverlay,
  OVERVIEW_MAX_ZOOM,
  type FlightRoute,
} from "@/lib/flight-route-geometry"

const DEFAULT_MAP_STYLE_URL = "https://tiles.openfreemap.org/styles/liberty"
const ROUTE_LINES = "flight-routes"
const AIRPORTS = "flight-airports"
const ROUTE_COUNTS = "flight-route-counts"
const ROUTE_COLOR = "#146c5c"
const INITIAL_VIEW = {
  center: [15, 20] as [number, number],
  zoom: 2,
}

type RouteMapProps = {
  routes: FlightRoute[]
  panel?: RefObject<HTMLDivElement | null>
  savedRouteId?: string
}

function cameraPadding(view: DOMRect, panel?: DOMRect) {
  const padding = { top: 40, right: 40, bottom: 40, left: 40 }
  if (!panel) return padding
  if (panel.width > view.width / 2) {
    padding.bottom = Math.min(view.height - 80, view.bottom - panel.top + 16)
  } else {
    padding.left = panel.right - view.left + 20
  }
  return padding
}

function revealRoute(
  map: maplibregl.Map,
  route: FlightRoute,
  view: DOMRect,
  padding: ReturnType<typeof cameraPadding>,
) {
  const { bounds } = buildFlightRouteOverlay([route])
  if (!bounds) return
  const [[west, south], [east, north]] = bounds
  // Check the copy nearest the current camera, including antimeridian crossings.
  const shift =
    360 * Math.round((map.getCenter().lng - (west + east) / 2) / 360)
  const visible = [west + shift, east + shift].every((lng) =>
    [south, north].every((lat) => {
      const { x, y } = map.project([lng, lat])
      return (
        x >= padding.left &&
        x <= view.width - padding.right &&
        y >= padding.top &&
        y <= view.height - padding.bottom
      )
    }),
  )
  if (!visible)
    map.fitBounds(
      [
        [west + shift, south],
        [east + shift, north],
      ],
      { duration: 500, maxZoom: OVERVIEW_MAX_ZOOM, padding },
    )
}

export function RouteMap({ routes, panel, savedRouteId }: RouteMapProps) {
  const containerRef = useRef<HTMLDivElement>(null)
  const mapRef = useRef<maplibregl.Map>(null)
  const displayed = useRef<FlightRoute[] | null>(null)
  const overlay = useMemo(() => buildFlightRouteOverlay(routes), [routes])

  const applyOverlay = useEffectEvent((map: maplibregl.Map) => {
    const { lines, airports, labels, bounds } = overlay
    const lineSource = map.getSource<maplibregl.GeoJSONSource>(ROUTE_LINES)
    const airportSource = map.getSource<maplibregl.GeoJSONSource>(AIRPORTS)
    const countSource = map.getSource<maplibregl.GeoJSONSource>(ROUTE_COUNTS)
    if (lineSource && airportSource && countSource) {
      void lineSource.setData(lines)
      void airportSource.setData(airports)
      void countSource.setData(labels)
    } else {
      // Preserve string route IDs through MapLibre's vector tile conversion.
      map.addSource(ROUTE_LINES, {
        type: "geojson",
        data: lines,
        promoteId: "routeId",
        tolerance: 0,
      })
      map.addLayer({
        id: ROUTE_LINES,
        type: "line",
        source: ROUTE_LINES,
        layout: { "line-cap": "round", "line-join": "round" },
        paint: { "line-color": ROUTE_COLOR, "line-width": 2.5 },
      })
      map.addSource(AIRPORTS, { type: "geojson", data: airports })
      map.addLayer({
        id: AIRPORTS,
        type: "circle",
        source: AIRPORTS,
        paint: {
          "circle-color": ROUTE_COLOR,
          "circle-radius": 4,
          "circle-stroke-color": "#fff",
          "circle-stroke-width": 1.5,
        },
      })
      map.addSource(ROUTE_COUNTS, {
        type: "geojson",
        data: labels,
        promoteId: "routeId",
      })
      map.addLayer({
        id: ROUTE_COUNTS,
        type: "symbol",
        source: ROUTE_COUNTS,
        layout: {
          "text-field": ["to-string", ["get", "count"]],
          "text-font": ["Noto Sans Regular"],
          "text-size": 13,
          "text-offset": [0, -0.85],
          "text-overlap": "never",
        },
        paint: {
          "text-color": "#103e36",
          "text-halo-color": "#fff",
          "text-halo-width": 1.5,
        },
      })
    }

    const view = containerRef.current?.getBoundingClientRect()
    if (!view || displayed.current === routes) return
    const initial = displayed.current === null
    displayed.current = routes
    const padding = cameraPadding(view, panel?.current?.getBoundingClientRect())
    const saved = routes.find((route) => route.id === savedRouteId)
    if (saved) revealRoute(map, saved, view, padding)
    else if (initial && bounds)
      map.fitBounds(bounds, {
        duration: 0,
        maxZoom: OVERVIEW_MAX_ZOOM,
        padding,
      })
  })

  useEffect(() => {
    if (!containerRef.current) {
      return
    }

    maplibregl.setWorkerUrl(mapWorkerUrl)

    const map = new maplibregl.Map({
      attributionControl: false,
      center: INITIAL_VIEW.center,
      container: containerRef.current,
      renderWorldCopies: true,
      style: DEFAULT_MAP_STYLE_URL,
      zoom: INITIAL_VIEW.zoom,
    })
    mapRef.current = map

    map.addControl(new maplibregl.NavigationControl(), "top-right")
    map.addControl(
      new maplibregl.AttributionControl({ compact: true }),
      "bottom-right",
    )
    map.on("style.load", () => {
      map.resize()
      applyOverlay(map)
    })

    return () => {
      mapRef.current = null
      displayed.current = null
      map.remove()
    }
  }, [])

  useEffect(() => {
    const map = mapRef.current
    if (map?.getSource(ROUTE_LINES)) applyOverlay(map)
  }, [overlay])

  return (
    <div className="relative h-full min-h-full w-full">
      <div
        ref={containerRef}
        aria-label="Route map"
        className="absolute inset-0 h-full min-h-full w-full"
        data-testid="route-map"
      />
    </div>
  )
}

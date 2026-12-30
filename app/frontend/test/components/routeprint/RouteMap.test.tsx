import { render, screen } from "@testing-library/react"
import type { GeoJSONSourceSpecification } from "maplibre-gl"
import { afterEach, describe, expect, it, vi } from "vitest"

const {
  eventHandlers,
  attributionControlConstructor,
  mapConstructor,
  mapInstance,
  source,
  navigationControlConstructor,
  setWorkerUrl,
} = vi.hoisted(() => {
  const eventHandlers = new globalThis.Map<string, () => void>()
  const source = { setData: vi.fn() }
  const mapInstance = {
    addControl: vi.fn(),
    addLayer: vi.fn(),
    addSource:
      vi.fn<(id: string, options: GeoJSONSourceSpecification) => void>(),
    fitBounds: vi.fn<(bounds: [[number, number], [number, number]]) => void>(),
    getSource: vi.fn(),
    project: vi.fn(() => ({ x: 640, y: 300 })),
    getCenter: () => ({ lng: 180 }),
    on: vi.fn((event: string, handler: () => void) => {
      eventHandlers.set(event, handler)
    }),
    remove: vi.fn(),
    resize: vi.fn(),
  }

  return {
    attributionControlConstructor: vi.fn(function AttributionControl() {}),
    eventHandlers,
    mapConstructor: vi.fn(function Map() {
      return mapInstance
    }),
    mapInstance,
    navigationControlConstructor: vi.fn(function NavigationControl() {}),
    setWorkerUrl: vi.fn(),
    source,
  }
})

vi.mock("maplibre-gl", () => ({
  AttributionControl: attributionControlConstructor,
  Map: mapConstructor,
  NavigationControl: navigationControlConstructor,
  setWorkerUrl,
}))

import { RouteMap } from "../../../components/routeprint/route-map"
import type { FlightRoute } from "@/lib/flight-route-geometry"

const route: FlightRoute = {
  id: "first:second",
  from: [179.8, -17],
  to: [-179.7, -17],
  count: 2,
}

describe("RouteMap", () => {
  afterEach(() => {
    eventHandlers.clear()
    mapInstance.getSource.mockReset()
    vi.clearAllMocks()
  })

  it("initializes MapLibre with the shared vector basemap", () => {
    render(<RouteMap routes={[]} />)

    expect(screen.getByTestId("route-map")).toBeVisible()
    expect(mapConstructor).toHaveBeenCalledWith(
      expect.objectContaining({
        attributionControl: false,
        style: "https://tiles.openfreemap.org/styles/liberty",
      }),
    )
    expect(attributionControlConstructor).toHaveBeenCalledWith({
      compact: true,
    })
    expect(navigationControlConstructor).toHaveBeenCalledOnce()
    expect(setWorkerUrl).toHaveBeenCalledWith(
      expect.stringContaining("maplibre-gl-worker"),
    )

    eventHandlers.get("style.load")?.()

    expect(mapInstance.resize).toHaveBeenCalledOnce()
  })

  it("keeps visible saves steady and fits hidden saves past the panel only once", () => {
    const panel = { current: document.createElement("div") }
    panel.current.getBoundingClientRect = () => new DOMRect(20, 20, 350, 400)
    const { rerender } = render(<RouteMap routes={[]} panel={panel} />)
    screen.getByTestId("route-map").getBoundingClientRect = () =>
      new DOMRect(0, 0, 1000, 700)
    eventHandlers.get("style.load")?.()
    mapInstance.getSource.mockReturnValue(source)
    rerender(
      <RouteMap routes={[route]} panel={panel} savedRouteId={route.id} />,
    )
    expect(mapInstance.fitBounds).not.toHaveBeenCalled()
    mapInstance.project.mockReturnValue({ x: 160, y: 220 })
    rerender(
      <RouteMap
        routes={[{ ...route, count: 3 }]}
        panel={panel}
        savedRouteId={route.id}
      />,
    )
    eventHandlers.get("style.load")?.()
    expect(mapInstance.fitBounds).toHaveBeenCalledOnce()
    expect(mapInstance.fitBounds).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({
        padding: { left: 390, right: 40, top: 40, bottom: 40 },
      }),
    )
    expect(mapConstructor).toHaveBeenCalledOnce()
  })

  it("removes the map on unmount", () => {
    const { unmount } = render(<RouteMap routes={[]} />)

    unmount()

    expect(mapInstance.remove).toHaveBeenCalled()
  })

  it("installs shared layers, updates their data, and restores them with fresh data on style reload", () => {
    const { rerender } = render(<RouteMap routes={[route]} />)
    eventHandlers.get("style.load")?.()

    expect(mapInstance.addLayer).toHaveBeenCalledWith(
      expect.objectContaining({ type: "line" }),
    )
    expect(mapInstance.addLayer).toHaveBeenCalledWith(
      expect.objectContaining({ type: "circle", source: "flight-airports" }),
    )
    expect(mapInstance.addLayer).toHaveBeenCalledWith(
      expect.objectContaining({ type: "symbol" }),
    )
    for (const id of ["flight-routes", "flight-route-counts"]) {
      expect(mapInstance.addSource).toHaveBeenCalledWith(
        id,
        expect.objectContaining({ promoteId: "routeId" }),
      )
    }
    expect(mapInstance.fitBounds.mock.calls[0]?.[0][1][0]).toBeCloseTo(180.3)

    const sources = {
      "flight-routes": { setData: vi.fn() },
      "flight-airports": { setData: vi.fn() },
      "flight-route-counts": { setData: vi.fn() },
    }
    const getSource = (id: keyof typeof sources) => sources[id]
    mapInstance.getSource.mockImplementation(getSource)
    const changedRoute = {
      ...route,
      count: 3,
      to: [150, 30],
    } satisfies FlightRoute
    rerender(<RouteMap routes={[changedRoute]} />)
    const changedAirports = {
      features: [
        { geometry: { coordinates: route.from } },
        { geometry: { coordinates: changedRoute.to } },
      ],
    }
    const endpoints: unknown = expect.arrayContaining([
      changedRoute.from,
      changedRoute.to,
    ])
    const changedLines = {
      features: [{ geometry: { type: "LineString", coordinates: endpoints } }],
    }
    const expected = {
      "flight-routes": changedLines,
      "flight-airports": changedAirports,
      "flight-route-counts": { features: [{ properties: { count: 3 } }] },
    }
    for (const [id, data] of Object.entries(expected)) {
      expect(
        sources[id as keyof typeof sources].setData.mock.lastCall?.[0],
      ).toMatchObject(data)
    }

    mapInstance.addSource.mockClear()
    mapInstance.getSource.mockReturnValue(undefined)
    eventHandlers.get("style.load")?.()
    for (const [id, data] of Object.entries(expected)) {
      const restored = mapInstance.addSource.mock.calls.find(
        ([key]) => key === id,
      )
      expect(restored?.[1].data).toMatchObject(data)
    }
    expect(mapConstructor).toHaveBeenCalledOnce()
    expect(mapInstance.fitBounds).toHaveBeenCalledOnce()

    mapInstance.getSource.mockImplementation(getSource)
    rerender(<RouteMap routes={[]} />)
    for (const layer of Object.values(sources)) {
      expect(layer.setData).toHaveBeenLastCalledWith({
        type: "FeatureCollection",
        features: [],
      })
    }
  })
})

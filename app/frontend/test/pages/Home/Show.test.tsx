import { router } from "@inertiajs/react"
import userEvent from "@testing-library/user-event"
import { formProps } from "../Flights/fixtures"
import { act, fireEvent, screen } from "@testing-library/react"
import { afterEach, describe, expect, it, vi } from "vitest"

import HomeShow from "../../../pages/Home/Show"
import { renderInertiaPage } from "../../inertia"

vi.mock("../../../components/routeprint/route-map", () => ({
  RouteMap: () => <div data-testid="route-map" />,
}))

describe("HomeShow", () => {
  afterEach(() => {
    vi.restoreAllMocks()
    vi.useRealTimers()
  })
  it("renders through the Inertia test harness", () => {
    renderInertiaPage(HomeShow, { flightRoutes: [] })

    expect(screen.queryByRole("form")).toBeNull()
    expect(screen.getByTestId("route-map")).toBeVisible()
  })
  it("keeps a collapsed draft and submits directly from the map", async () => {
    const post = vi.spyOn(router, "post").mockImplementation(() => {})
    const user = userEvent.setup()
    renderInertiaPage(HomeShow, { flightRoutes: [], flightForm: formProps })
    const toggle = screen.getByRole("button", {
      name: "Add flight",
      expanded: true,
    })
    await user.type(screen.getByLabelText("Flight number"), "AB12")
    await user.click(toggle)
    expect(screen.queryByRole("combobox")).toBeNull()
    await user.click(toggle)
    expect(screen.getByLabelText("Flight number")).toHaveValue("AB12")
    await user.click(screen.getByRole("button", { name: "Add" }))
    expect(post).toHaveBeenCalledWith(
      "/flights",
      expect.objectContaining({
        flight: {
          ...formProps.values,
          flight_number: "AB12",
          confirmed_duplicate: false,
        },
      }),
      expect.objectContaining({ preserveState: true, preserveUrl: true }),
    )
  })
  it("shows a temporary confirmation only after the server saves a flight", async () => {
    vi.useFakeTimers()
    const post = vi.spyOn(router, "post").mockImplementation(() => {})
    renderInertiaPage(HomeShow, { flightRoutes: [], flightForm: formProps })
    fireEvent.click(screen.getByRole("button", { name: "Add" }))
    const success = post.mock.calls[0]?.[2]?.onSuccess
    const page = {
      component: "Home/Show",
      url: "/",
      version: null,
      flash: {},
      rememberedState: {},
      rescuedProps: [],
      props: { errors: {}, flightForm: formProps },
    }
    await act(async () => {
      success?.(page)
      await vi.advanceTimersByTimeAsync(50)
    })
    expect(screen.queryByText(formProps.copy.added)).toBeNull()

    await act(async () => {
      success?.({
        ...page,
        props: { ...page.props, savedFlight: { routeId: "a:b", warnings: [] } },
      })
      await vi.advanceTimersByTimeAsync(50)
    })
    fireEvent.click(screen.getByRole("button", { name: "Add flight" }))
    expect(screen.getByText(formProps.copy.added)).toBeVisible()
    await act(async () => {
      await vi.advanceTimersByTimeAsync(4500)
    })
    expect(screen.queryByText(formProps.copy.added)).toBeNull()
  })

  it("keeps schedule warnings inline without replaying a success on page restore", () => {
    renderInertiaPage(HomeShow, {
      flightRoutes: [],
      flightForm: formProps,
      savedFlight: { routeId: "a:b", warnings: ["Time unresolved"] },
    })
    expect(screen.queryByText(formProps.copy.added)).toBeNull()
    expect(screen.getByRole("status")).toHaveTextContent("Time unresolved")
  })
})

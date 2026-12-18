import { router } from "@inertiajs/react"
import userEvent from "@testing-library/user-event"
import { formProps } from "../Flights/fixtures"
import { screen } from "@testing-library/react"
import { describe, expect, it, vi } from "vitest"

import HomeShow from "../../../pages/Home/Show"
import { renderInertiaPage } from "../../inertia"

vi.mock("../../../components/routeprint/route-map", () => ({
  RouteMap: () => <div data-testid="route-map" />,
}))

describe("HomeShow", () => {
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
    post.mockRestore()
  })
  it("reports success and schedule warnings on the map", () => {
    renderInertiaPage(HomeShow, {
      flightRoutes: [],
      flightForm: formProps,
      savedFlight: { routeId: "a:b", warnings: ["Time unresolved"] },
    })
    expect(screen.getByRole("status")).toHaveTextContent("Flight added")
    expect(screen.getByRole("status")).toHaveTextContent("Time unresolved")
  })
})

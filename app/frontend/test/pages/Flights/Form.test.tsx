import { router } from "@inertiajs/react"
import { fireEvent, screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { afterEach, describe, expect, it, vi } from "vitest"

import Form from "../../../pages/Flights/flight-form"
import { expectFormError } from "../../form-feedback"
import { renderInertiaPage } from "../../inertia"
import { formProps } from "./fixtures"

afterEach(() => vi.restoreAllMocks())

describe("Manual flight form", () => {
  it("shows a general submission error and allows retry", () => {
    const base = "Could not save this flight."
    renderInertiaPage(Form, { ...formProps, formErrors: { base } })
    expectFormError(base)
    expect(screen.getByRole("button", { name: "Add" })).toBeEnabled()
  })

  it("submits the edited date and optional schedule without browser timezone conversion", async () => {
    const post = vi.spyOn(router, "post").mockImplementation(() => {})
    const user = userEvent.setup()
    renderInertiaPage(Form, formProps)
    fireEvent.input(screen.getByLabelText("Departure date"), {
      target: { value: "2020-06-02" },
    })
    fireEvent.input(screen.getByLabelText("Departure time"), {
      target: { value: "12:30" },
    })
    await user.click(screen.getByRole("button", { name: "Add" }))
    expect(post.mock.calls[0]?.[1]).toEqual({
      flight: {
        ...formProps.values,
        departure_date: "2020-06-02",
        departure_time: "12:30",
        confirmed_duplicate: false,
      },
    })
  })

  it("uses the edit endpoint and preserves unknown carrier values", async () => {
    const patch = vi.spyOn(router, "patch").mockImplementation(() => {})
    const user = userEvent.setup()
    renderInertiaPage(Form, {
      ...formProps,
      editing: true,
      urls: { ...formProps.urls, submit: "/flights/1" },
    })
    await user.type(screen.getByLabelText("Flight number"), "AB123")
    await user.click(screen.getByRole("button", { name: "Save flight" }))
    expect(patch.mock.calls[0]?.[0]).toBe("/flights/1")
    expect(patch.mock.calls[0]?.[1]).toEqual({
      flight: {
        ...formProps.values,
        flight_number: "AB123",
        confirmed_duplicate: false,
      },
    })
  })

  it("sends explicit confirmation for an intentional similar flight", async () => {
    const post = vi.spyOn(router, "post").mockImplementation(() => {})
    const user = userEvent.setup()
    renderInertiaPage(Form, {
      ...formProps,
      duplicates: [formProps.exampleFlight],
    })
    await user.click(
      screen.getByRole("button", { name: "Save another flight" }),
    )
    expect(post.mock.calls[0]?.[1]).toEqual({
      flight: { ...formProps.values, confirmed_duplicate: true },
    })
  })
  it("requires only route and date and retains server errors and partial schedule", () => {
    renderInertiaPage(Form, {
      ...formProps,
      formErrors: { arrival_date: "Enter an arrival date" },
    })
    expect(screen.getByLabelText("Departure date")).toBeRequired()
    expect(screen.getByLabelText("From")).toHaveValue(
      "LHR · London Heathrow · GB",
    )
    expect(screen.getByLabelText("Departure time")).not.toBeRequired()
    expect(screen.getByLabelText("Departure time")).toHaveValue("")
    expect(
      screen.getByLabelText("Arrival date").closest("details"),
    ).toHaveAttribute("open")
    expect(screen.getByText("Enter an arrival date")).toBeVisible()
    const arrival = screen.getByLabelText("Arrival date")
    expect(arrival).toBeInvalid()
    expect(arrival).toHaveAccessibleDescription("Enter an arrival date")
    expect(
      screen.getByRole("alert").querySelector('svg[aria-hidden="true"]'),
    ).toBeInTheDocument()
    fireEvent.input(arrival, { target: { value: "2020-06-02" } })
    expect(arrival).toBeValid()
    expect(arrival).not.toHaveAttribute("aria-describedby")
    expect(screen.queryByRole("alert")).not.toBeInTheDocument()
    expect(screen.getByRole("button", { name: "Add" })).toBeEnabled()
  })

  it("blocks unselected carrier text until it is selected or cleared", async () => {
    const post = vi.spyOn(router, "post").mockImplementation(() => {})
    const user = userEvent.setup()
    renderInertiaPage(Form, formProps)
    const input = screen.getByLabelText("Airline")
    await user.type(input, "B")
    const save = screen.getByRole("button", { name: "Add" })
    await user.click(save)
    expect(input).toBeInvalid()
    expect(post).not.toHaveBeenCalled()
    await user.clear(input)
    await user.click(save)
    expect(post).toHaveBeenCalledOnce()
  })

  it("submits a date-only form with its stable creation identity", async () => {
    const post = vi.spyOn(router, "post").mockImplementation(() => {})
    const user = userEvent.setup()
    renderInertiaPage(Form, formProps)
    await user.click(screen.getByRole("button", { name: "Add" }))
    const [url, payload] = post.mock.calls[0] ?? []
    expect(url).toBe("/flights")
    expect(payload).toEqual({
      flight: { ...formProps.values, confirmed_duplicate: false },
    })
  })

  it("requires deliberate confirmation of a duplicate and clears it after date changes", async () => {
    const user = userEvent.setup()
    renderInertiaPage(Form, {
      ...formProps,
      duplicates: [formProps.exampleFlight],
    })
    expect(
      screen.getByRole("button", { name: "Save another flight" }),
    ).toBeVisible()
    await user.clear(screen.getByLabelText("Departure date"))
    expect(
      screen.queryByRole("button", { name: "Save another flight" }),
    ).not.toBeInTheDocument()
  })
})

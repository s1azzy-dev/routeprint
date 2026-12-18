import { render, screen, waitFor } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { afterEach, describe, expect, it, vi } from "vitest"
import AirportPicker from "../../../pages/Flights/airport-picker"
import { formProps } from "./fixtures"

afterEach(() => vi.unstubAllGlobals())

describe("Airport selection", () => {
  it("allows search and candidate selection entirely from the keyboard", async () => {
    const airport = formProps.exampleFlight.departureAirport
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () => Promise.resolve({ airports: [airport] }),
      }),
    )
    const change = vi.fn()
    const user = userEvent.setup()
    render(
      <AirportPicker
        id="origin"
        value={null}
        onChange={change}
        copy={formProps.copy}
        searchUrl="/airports/search"
      />,
    )
    await user.type(screen.getByRole("combobox"), "LHR")
    await screen.findByRole("option", { name: /London Heathrow/ })
    await user.keyboard("{ArrowDown}{Enter}")
    expect(change).toHaveBeenCalledWith(airport)
  })
  it("searches and selects closed historical airports without submitting a parent form", async () => {
    const airport = {
      ...formProps.exampleFlight.departureAirport,
      closed: true,
    }
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue({
        ok: true,
        json: () => Promise.resolve({ airports: [airport] }),
      }),
    )
    const change = vi.fn()
    const submit = vi.fn()
    render(
      <form onSubmit={submit}>
        <AirportPicker
          id="origin"
          value={null}
          onChange={change}
          copy={formProps.copy}
          searchUrl="/airports/search"
        />
      </form>,
    )
    const user = userEvent.setup()
    await user.type(screen.getByRole("combobox"), "LHR")
    expect(await screen.findByText("Closed")).toBeVisible()
    await user.click(screen.getByRole("option", { name: /London Heathrow/ }))
    expect(change).toHaveBeenCalledWith(airport)
    expect(submit).not.toHaveBeenCalled()
  })

  it("cancels stale requests, ignores late results and dismisses suggestions", async () => {
    let resolve!: (response: Response) => void
    const first = new Promise<Response>((done) => {
      resolve = done
    })
    const request = vi
      .fn<(url: string, options: RequestInit) => Promise<Response>>()
      .mockReturnValueOnce(first)
      .mockResolvedValue(
        Response.json({ airports: [formProps.exampleFlight.departureAirport] }),
      )
    vi.stubGlobal("fetch", request)
    const user = userEvent.setup()
    render(
      <AirportPicker
        id="origin"
        value={null}
        onChange={vi.fn()}
        copy={formProps.copy}
        searchUrl="/airports/search"
      />,
    )
    const input = screen.getByRole("combobox")
    await user.type(input, "LH")
    await waitFor(() => expect(request).toHaveBeenCalledOnce())
    await user.keyboard("R")
    expect(request.mock.calls[0]?.[1].signal?.aborted).toBe(true)
    await screen.findByRole("option")
    resolve(new Response(JSON.stringify({ airports: [] })))
    await user.keyboard("{Escape}")
    expect(screen.queryByRole("listbox")).toBeNull()
    expect(input).toHaveFocus()
    expect(screen.queryByRole("dialog")).toBeNull()
  })

  it("shows recoverable network feedback", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("offline")))
    const user = userEvent.setup()
    render(
      <AirportPicker
        id="origin"
        value={null}
        onChange={() => {}}
        copy={formProps.copy}
        searchUrl="/airports/search"
      />,
    )
    await user.type(screen.getByRole("combobox"), "LHR")
    expect(await screen.findByText(formProps.copy.search_error)).toBeVisible()
  })
})

import { render, screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { afterEach, describe, expect, it, vi } from "vitest"

import AirlinePicker, {
  type AirlineChoice,
  type AirlinePickerCopy,
} from "../../../components/routeprint/airline-picker"
import { expectFormError } from "../../form-feedback"

const copy: AirlinePickerCopy = {
  addAction: "Add airline",
  addDescription: "Add a shared unverified airline.",
  addTitle: "Add missing airline",
  cancel: "Back to search",
  confirmation: "I checked the search results",
  createAction: "Add airline",
  creating: "Adding airline…",
  fields: {
    code: { description: "Two or three characters", label: "Airline code" },
    country: { label: "Country", none: "Not specified" },
    name: { label: "Airline name" },
  },
  inactive: "Inactive",
  noResults: "No airlines found",
  pending: "Unverified",
  searchError: "Could not search. Try again.",
  select: "Select an airline or clear the field",
  searchLabel: "Airline name or code",
  searching: "Searching…",
  submitError: "Could not add the airline. Check the fields and try again.",
  validation: {
    code: "Use a two-character or three-letter code.",
    confirmation: "Confirm that you checked the results.",
    country: "Choose a valid country.",
    name: "Enter an airline name.",
  },
}

const choice = {
  countryName: "United Kingdom",
  id: "airline-1",
  inactive: true,
  name: "Example Air",
  pending: true,
  preferredCode: "E1",
}

afterEach(() => {
  vi.unstubAllGlobals()
})

describe("AirlinePicker", () => {
  it("keeps a selected pending carrier visibly labelled", () => {
    render(
      <AirlinePicker
        copy={copy}
        clear="Clear"
        countries={[]}
        onChange={() => {}}
        searchUrl="/airlines/search"
        submitUrl="/airlines"
        value={choice}
      />,
    )
    expect(screen.getByText("Unverified")).toBeVisible()
    expect(screen.getByText("Inactive")).toBeVisible()
  })
  it("selects a searched airline using keyboard navigation", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue(jsonResponse({ airlines: [choice] })),
    )
    const onChange = vi.fn()
    const user = userEvent.setup()
    renderPicker({ onChange })
    await user.type(screen.getByRole("combobox"), "Example")
    await screen.findByRole("option", { name: /Example Air/ })
    await user.keyboard("{ArrowDown}{Enter}")
    expect(onChange).toHaveBeenCalledWith(choice)
  })
  it("searches and selects a clearly labelled candidate", async () => {
    const fetchMock = vi
      .fn()
      .mockResolvedValue(jsonResponse({ airlines: [choice] }))
    const onChange = vi.fn()
    vi.stubGlobal("fetch", fetchMock)
    const user = userEvent.setup()

    renderPicker({ onChange })
    await user.type(screen.getByRole("combobox"), "Example")

    expect(await screen.findByText("Example Air")).toBeVisible()
    expect(screen.getByText("Unverified")).toBeVisible()
    expect(screen.getByText("Inactive")).toBeVisible()
    await user.click(screen.getByRole("option", { name: /Example Air/ }))
    expect(onChange).toHaveBeenCalledWith(choice)
  })

  it("links each airline validation message to its own control", async () => {
    await submitRejectedAirline({
      name: [],
      code: [],
      country_id: [],
      confirmed: [],
    })
    for (const [label, message] of [
      [copy.fields.name.label, copy.validation.name],
      [copy.fields.code.label, copy.validation.code],
      [copy.fields.country.label, copy.validation.country],
      [copy.confirmation, copy.validation.confirmation],
    ] as const) {
      const control = screen.getByLabelText(label)
      expect(control).toBeInvalid()
      expect(control).toHaveAccessibleDescription(message)
    }
  })

  it("keeps a failed airline submission available for retry", async () => {
    await submitRejectedAirline({ base: [] })
    expectFormError(copy.submitError)
    expect(screen.getByRole("button", { name: "Add airline" })).toBeEnabled()
  })

  it("submits a confirmed missing airline and selects the returned candidate", async () => {
    const fetchMock = vi
      .fn()
      .mockResolvedValueOnce(jsonResponse({ airlines: [] }))
      .mockResolvedValueOnce(
        jsonResponse({ airline: choice, reused: false }, 201),
      )
    const onChange = vi.fn()
    vi.stubGlobal("fetch", fetchMock)
    const user = userEvent.setup()

    renderPicker({ onChange })
    await user.type(screen.getByRole("combobox"), "Example Air")
    await user.click(await screen.findByRole("button", { name: "Add airline" }))
    await user.type(screen.getByLabelText("Airline code"), "E1")
    await user.click(screen.getByLabelText("I checked the search results"))
    await user.click(screen.getByRole("button", { name: "Add airline" }))

    expect(onChange).toHaveBeenCalledWith(choice)
    expect(fetchMock).toHaveBeenLastCalledWith(
      "/airlines",
      expect.objectContaining({
        body: JSON.stringify({
          airline: {
            code: "E1",
            confirmed: true,
            country_id: null,
            name: "Example Air",
          },
        }),
        method: "POST",
      }),
    )
  })
})

async function submitRejectedAirline(errors: Record<string, string[]>) {
  vi.stubGlobal(
    "fetch",
    vi
      .fn()
      .mockResolvedValueOnce(jsonResponse({ airlines: [] }))
      .mockResolvedValueOnce(jsonResponse({ errors }, 422)),
  )
  const user = userEvent.setup()
  renderPicker({ onChange: vi.fn() })
  await user.type(screen.getByRole("combobox"), "Example Air")
  await user.click(await screen.findByRole("button", { name: "Add airline" }))
  await user.click(screen.getByLabelText(copy.confirmation))
  await user.click(screen.getByRole("button", { name: "Add airline" }))
}

function renderPicker({
  onChange,
}: {
  onChange: (value: AirlineChoice | null) => void
}) {
  return render(
    <AirlinePicker
      copy={copy}
      clear="Clear"
      countries={[]}
      onChange={onChange}
      searchUrl="/airlines/search"
      submitUrl="/airlines"
      value={null}
    />,
  )
}

function jsonResponse(body: unknown, status = 200) {
  return {
    json: () => Promise.resolve(body),
    ok: status >= 200 && status < 300,
    status,
  } as Response
}

import { screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { describe, expect, it, vi } from "vitest"

import { router } from "@inertiajs/react"

import Index from "../../../../../pages/Admin/Imports/Airlines/Index"
import { renderInertiaPage } from "../../../../inertia"

const props = {
  copy: {
    actions: { start: "Start refresh" },
    columns: {
      mode: "Mode",
      parameters: "Parameters",
      progress: "Progress",
      source: "Source",
      status: "Status",
      timestamps: "Timestamps",
    },
    description: "Review airline imports.",
    emptyDescription: "Start a refresh.",
    emptyTitle: "No airline imports yet",
    heading: "Airline imports",
    pagination: {
      label: "Airline import pages",
      next: "Next",
      previous: "Previous",
      summary: "Showing 1-1 of 1 runs",
    },
    progress: { failed: "failed", issues: "issues" },
    statuses: { failed: "Failed", running: "Running", succeeded: "Succeeded" },
    tableCaption: "Airline source runs",
    timestamps: { pending: "Still running" },
    title: "Airline imports",
    toolbarLabel: "Admin",
  },
  navigation: { sections: [] },
  pagination: {
    currentPage: 1,
    nextUrl: null,
    previousUrl: null,
    totalCount: 1,
    totalPages: 1,
  },
  runs: [
    {
      completedCount: 1,
      createdAt: "2026-07-16T08:00:00Z",
      failedCount: 0,
      finishedAt: "2026-07-16T08:05:00Z",
      id: 1,
      issueCount: 0,
      mode: "full",
      parameters: {
        queryVersion: "1",
        parserVersion: "2",
      },
      sourceKey: "wikidata_airlines",
      startedAt: "2026-07-16T08:00:01Z",
      status: "succeeded",
      totalCount: 1,
    },
  ],
  urls: {
    create: "/admin/imports/airlines",
    index: "/admin/imports/airlines",
  },
}

describe("Admin airline imports index", () => {
  it("renders airline source history through the shared import table", () => {
    renderInertiaPage(Index, props, {}, "/admin/imports/airlines")

    expect(screen.getByRole("main", { name: "Airline imports" })).toBeVisible()
    expect(screen.getByText("wikidata_airlines")).toBeVisible()
    expect(screen.getByText(/queryVersion:/)).toBeVisible()
  })

  it("starts the Wikidata import from the page action", async () => {
    const user = userEvent.setup()
    const post = vi.spyOn(router, "post").mockImplementation(() => undefined)

    renderInertiaPage(Index, props)
    await user.click(screen.getByRole("button", { name: "Start refresh" }))

    expect(post).toHaveBeenCalledWith("/admin/imports/airlines")
    post.mockRestore()
  })
})

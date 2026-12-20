import { act, screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { describe, expect, it, vi } from "vitest"

import { router } from "@inertiajs/react"

import Index from "../../../../../pages/Admin/Imports/Countries/Index"
import { renderInertiaPage } from "../../../../inertia"

const props = {
  copy: {
    actions: { start: "Start refresh" },
    finalization: {
      action: "Finalize",
      cancel: "Cancel",
      description: "Unfinished items will fail.",
    },
    columns: {
      mode: "Mode",
      parameters: "Parameters",
      progress: "Progress",
      source: "Source",
      status: "Status",
      timestamps: "Timestamps",
    },
    description: "Review country imports.",
    emptyDescription: "Start a refresh.",
    emptyTitle: "No country imports yet",
    heading: "Country imports",
    pagination: {
      label: "Country import pages",
      next: "Next",
      previous: "Previous",
      summary: "Showing 1-1 of 1 runs",
    },
    progress: { failed: "failed", issues: "issues" },
    statuses: { failed: "Failed", running: "Running", succeeded: "Succeeded" },
    tableCaption: "Country source runs",
    timestamps: { pending: "Still running" },
    title: "Country imports",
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
      finalizeUrl: null,
      finalizeInMs: 0,
      finishedAt: "2026-07-16T08:05:00Z",
      id: 1,
      issueCount: 0,
      mode: "full",
      parameters: {
        cldrRelease: "48.2.1",
        ourairportsParserVersion: "1",
        cldrParserVersion: "2",
      },
      sourceKey: "country_catalog",
      startedAt: "2026-07-16T08:00:01Z",
      status: "succeeded",
      totalCount: 1,
    },
  ],
  urls: {
    create: "/admin/imports/countries",
    index: "/admin/imports/countries",
  },
}

describe("Admin country imports index", () => {
  it("renders country source history through the shared import table", () => {
    renderInertiaPage(Index, props, {}, "/admin/imports/countries")

    expect(screen.getByRole("main", { name: "Country imports" })).toBeVisible()
    expect(screen.getByText("country_catalog")).toBeVisible()
    expect(screen.getByText(/cldrRelease:/)).toBeVisible()
  })

  it("shows finalization at the deadline without a server request", async () => {
    vi.useFakeTimers()
    try {
      renderInertiaPage(Index, {
        ...props,
        runs: [
          {
            ...props.runs[0]!,
            status: "running",
            finishedAt: null,
            finalizeUrl: "/admin/imports/countries/1/finalize",
            finalizeInMs: 1000,
          },
        ],
      })
      expect(screen.queryByText("Finalize")).toBeNull()
      await act(async () => {
        await vi.advanceTimersByTimeAsync(1000)
      })
      expect(screen.getByText("Finalize")).toBeVisible()
    } finally {
      vi.useRealTimers()
    }
  })

  it("renders a pending run and a failed run with issues", () => {
    renderInertiaPage(Index, {
      ...props,
      runs: [
        {
          ...props.runs[0]!,
          id: 2,
          status: "running",
          completedCount: 0,
          finishedAt: null,
        },
        {
          ...props.runs[0]!,
          status: "failed",
          completedCount: 0,
          failedCount: 1,
          issueCount: 2,
        },
      ],
    })
    expect(screen.getByText("Running")).toBeVisible()
    expect(screen.getByText("Failed")).toBeVisible()
    expect(screen.getByText("Still running")).toBeVisible()
    expect(screen.getByText("1 failed")).toBeVisible()
    expect(screen.getByText("2 issues")).toBeVisible()
    expect(screen.getAllByText("cldrParserVersion:")).toHaveLength(2)
  })

  it("starts the composite refresh from the page action", async () => {
    const user = userEvent.setup()
    const post = vi.spyOn(router, "post").mockImplementation(() => undefined)

    renderInertiaPage(Index, props)
    await user.click(screen.getByRole("button", { name: "Start refresh" }))

    expect(post).toHaveBeenCalledWith("/admin/imports/countries")
    post.mockRestore()
  })
})

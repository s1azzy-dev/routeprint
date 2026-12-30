import { router } from "@inertiajs/react"
import { screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { expect, it, vi } from "vitest"

import Index from "../../../../pages/Admin/Airlines/Index"
import { renderInertiaPage } from "../../../inertia"

it("requires a selected target and confirmation before merging", async () => {
  const user = userEvent.setup()
  const patch = vi.spyOn(router, "patch").mockImplementation(() => undefined)
  const confirm = vi
    .spyOn(window, "confirm")
    .mockReturnValueOnce(false)
    .mockReturnValueOnce(true)
  const copy = {
    title: "Review",
    heading: "Pending",
    description: "Review carriers",
    empty: "Empty",
    user: "User",
    original: "Original",
    candidate: "Candidate",
    actions: "Actions",
    name: "Name",
    country: "Country",
    code: "Code",
    status: "Status",
    active: "Active",
    inactive: "Inactive",
    unknown: "Unknown",
    save: "Save",
    approve: "Approve",
    reject: "Reject",
    merge: "Merge",
    match: "Match",
    confirm: "Confirm?",
    previous: "Previous",
    next: "Next",
  }
  renderInertiaPage(Index, {
    copy,
    navigation: { sections: [] },
    previous: null,
    following: null,
    rows: [
      {
        id: "1",
        name: "Air",
        country: null,
        code: null,
        created: "2026",
        url: "/admin/airlines/1",
        submission: null,
        status: "unknown",
        matches: [{ id: "2", name: "Air", country: "GB", codes: ["AA"] }],
      },
    ],
  })
  const merge = screen.getByRole("button", { name: "Merge" })
  expect(merge).toBeDisabled()
  await user.selectOptions(screen.getByLabelText(/Match/), "2")
  await user.click(merge)
  expect(patch).not.toHaveBeenCalled()
  await user.click(merge)
  expect(patch).toHaveBeenCalledWith(
    "/admin/airlines/1",
    { decision: "merge", target_id: "2" },
    expect.anything(),
  )
  confirm.mockRestore()
  patch.mockRestore()
})

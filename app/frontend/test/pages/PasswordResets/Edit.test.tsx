import { screen } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { router } from "@inertiajs/react"
import { describe, expect, it, vi } from "vitest"

import Edit, {
  type PasswordResetEditProps,
} from "../../../pages/PasswordResets/Edit"
import { expectFormError } from "../../form-feedback"
import { renderInertiaPage } from "../../inertia"

const props: PasswordResetEditProps = {
  copy: {
    heading: "Choose a new password",
    password: "Password",
    passwordConfirmation: "Confirm password",
    signInLink: "Back to sign in",
    signInPrompt: "Need the sign-in page?",
    submit: "Update password",
  },
  formError: null,
  urls: {
    submit: "/password-reset",
    signIn: "/sign_in",
  },
}

describe("PasswordResets/Edit", () => {
  it("renders the reset consume form", () => {
    window.history.replaceState(
      null,
      "",
      "/password-reset/edit#synthetic-fragment",
    )
    renderInertiaPage(Edit, props)
    expect(window.location.hash).toBe("")

    expect(
      screen.getByRole("heading", { name: "Choose a new password" }),
    ).toBeVisible()
    expect(screen.getByLabelText("Password")).toHaveAttribute(
      "autocomplete",
      "new-password",
    )
    expect(screen.getByLabelText("Confirm password")).toHaveAttribute(
      "autocomplete",
      "new-password",
    )
    expect(
      screen.getByRole("button", { name: "Update password" }),
    ).toHaveAttribute("type", "submit")
    expect(
      screen.getByRole("link", { name: "Back to sign in" }),
    ).toHaveAttribute("href", "/sign_in")
  })

  it("submits the fragment in the request body after clearing the URL", async () => {
    const patch = vi.spyOn(router, "patch").mockImplementation(() => undefined)
    window.history.replaceState(
      null,
      "",
      "/password-reset/edit#synthetic-fragment",
    )
    renderInertiaPage(Edit, props)
    await userEvent.click(
      screen.getByRole("button", { name: "Update password" }),
    )
    expect(patch.mock.calls[0]?.[0]).toBe("/password-reset")
    expect(patch.mock.calls[0]?.[1]).toMatchObject({
      password_reset: { token: "synthetic-fragment" },
    })
    patch.mockRestore()
  })

  it("renders a generic reset error", () => {
    renderInertiaPage(Edit, {
      ...props,
      formError: "That password reset link is invalid or expired.",
    })

    expectFormError("That password reset link is invalid or expired.")
  })
})

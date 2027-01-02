import { screen } from "@testing-library/react"
import { describe, expect, it } from "vitest"

import SignIn, { type SignInProps } from "../../../pages/Auth/SignIn"
import { expectFormError } from "../../form-feedback"
import { renderInertiaPage } from "../../inertia"

const props: SignInProps = {
  copy: {
    email: "Email",
    heading: "Sign in",
    password: "Password",
    passwordReset: "Forgot your password?",
    submit: "Sign in",
    switchLink: "Create an account",
    switchPrompt: "New here?",
  },
  formError: null,
  urls: {
    signUp: "/sign_up",
    passwordReset: "/password-reset/new",
    submit: "/sign_in",
  },
  values: {
    email: null,
  },
}

describe("Auth/SignIn", () => {
  it("renders the sign-in form with a registration link", () => {
    renderInertiaPage(SignIn, props)

    expect(screen.queryByRole("alert")).not.toBeInTheDocument()
    expect(screen.getByRole("heading", { name: "Sign in" })).toBeVisible()
    expect(screen.getByLabelText("Email")).toHaveAttribute(
      "autocomplete",
      "email",
    )
    expect(screen.getByLabelText("Password")).toHaveAttribute(
      "type",
      "password",
    )
    expect(screen.getByRole("button", { name: "Sign in" })).toHaveAttribute(
      "type",
      "submit",
    )
    expect(
      screen.getByRole("link", { name: "Create an account" }),
    ).toHaveAttribute("href", "/sign_up")
    expect(
      screen.getByRole("link", { name: "Forgot your password?" }),
    ).toHaveAttribute("href", "/password-reset/new")
  })

  it("hides the entire registration prompt when sign-up is closed", () => {
    renderInertiaPage(SignIn, {
      ...props,
      urls: { ...props.urls, signUp: null },
    })

    expect(screen.queryByText("New here?")).not.toBeInTheDocument()
    expect(screen.queryByText("Create an account")).not.toBeInTheDocument()
    expect(screen.getByRole("button", { name: "Sign in" })).toBeVisible()
  })

  it("renders a generic error without password values", () => {
    renderInertiaPage(SignIn, {
      ...props,
      formError: "Email or password is incorrect.",
      values: { email: "user@example.com" },
    })

    expectFormError("Email or password is incorrect.")
    expect(screen.getByLabelText("Email")).toHaveValue("user@example.com")
    expect(screen.getByLabelText("Password")).toHaveValue("")
  })
})

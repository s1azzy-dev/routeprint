import { screen } from "@testing-library/react"
import { expect } from "vitest"

export function expectFormError(message: string) {
  const alert = screen.getByRole("alert")
  expect(alert).toBeVisible()
  expect(alert).toHaveTextContent(message)
  expect(alert.querySelector('svg[aria-hidden="true"]')).toBeInTheDocument()
}

import { EventEmitter } from "node:events"
import { act, render, screen } from "@testing-library/react"
import { expect, it, vi } from "vitest"

import {
  Carousel,
  CarouselNext,
  CarouselPrevious,
} from "../../components/ui/carousel"

const api = Object.assign(new EventEmitter(), {
  canScrollPrev: vi.fn(() => false),
  canScrollNext: vi.fn(() => true),
})

vi.mock("embla-carousel-react", () => ({ default: () => [null, api] }))

it("tracks navigation on select and reInit and unsubscribes on unmount", () => {
  const { unmount } = render(
    <Carousel>
      <CarouselPrevious />
      <CarouselNext />
    </Carousel>,
  )
  const previous = screen.getByRole("button", { name: "Previous slide" })
  const next = screen.getByRole("button", { name: "Next slide" })
  expect(previous).toBeDisabled()
  expect(next).toBeEnabled()

  api.canScrollPrev.mockReturnValue(true)
  api.canScrollNext.mockReturnValue(false)
  act(() => {
    api.emit("select", api)
  })
  expect(previous).toBeEnabled()
  expect(next).toBeDisabled()

  api.canScrollNext.mockReturnValue(true)
  act(() => {
    api.emit("reInit", api)
  })
  expect(next).toBeEnabled()

  unmount()
  expect(api.listenerCount("select")).toBe(0)
  expect(api.listenerCount("reInit")).toBe(0)
})

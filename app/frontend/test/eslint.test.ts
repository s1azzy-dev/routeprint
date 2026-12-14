import { ESLint } from "eslint"
import { expect, it } from "vitest"

it("enforces typed, Hooks and accessibility rules together in TSX", async () => {
  const eslint = new ESLint()
  const config: unknown = await eslint.calculateConfigForFile(
    "app/frontend/pages/Home/Show.tsx",
  )

  // The lint command uses --quiet, so a warning would silently skip the rule.
  expect(config).toMatchObject({
    rules: {
      "@typescript-eslint/no-floating-promises": [2],
      "react-hooks/rules-of-hooks": [2],
      "react-hooks/exhaustive-deps": [2],
      "jsx-a11y/alt-text": [2],
    },
  })
})

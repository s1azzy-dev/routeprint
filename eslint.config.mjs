import jsxA11y from "@htmlacademy/eslint-plugin-jsx-a11y"
import { defineConfig } from "eslint/config"
import eslintConfigPrettier from "eslint-config-prettier"
import reactHooks from "eslint-plugin-react-hooks"
import tseslint from "typescript-eslint"

export default defineConfig(
  {
    ignores: [
      "app/assets/builds/**",
      "app/javascript/**",
      "coverage/**",
      "eslint.config.mjs",
      "**/*.cjs",
      "**/*.js",
      "**/*.mjs",
      "node_modules/**",
      "public/vite*/**",
      "tmp/**",
      "vendor/**",
    ],
  },
  {
    files: ["app/frontend/**/*.{ts,tsx}", "vite.config.ts"],
    extends: [tseslint.configs.recommendedTypeChecked],
    languageOptions: {
      parserOptions: {
        projectService: true,
        tsconfigRootDir: import.meta.dirname,
      },
    },
  },
  {
    files: ["app/frontend/**/*.{ts,tsx}"],
    extends: [reactHooks.configs.flat.recommended],
    rules: { "react-hooks/exhaustive-deps": "error" },
  },
  {
    files: ["app/frontend/**/*.tsx"],
    extends: [jsxA11y.flatConfigs.recommended],
  },
  eslintConfigPrettier,
)

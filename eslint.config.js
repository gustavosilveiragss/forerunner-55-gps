import js from "@eslint/js";
import tseslint from "typescript-eslint";

export default tseslint.config(
    { ignores: ["**/dist", "**/.wrangler", "watch/out"] },
    { linterOptions: { noInlineConfig: true, reportUnusedDisableDirectives: "error" } },
    js.configs.recommended,
    ...tseslint.configs.strict,
    { rules: { "no-console": "error", "max-params": ["error", 6], "max-lines-per-function": ["error", 60] } },
);

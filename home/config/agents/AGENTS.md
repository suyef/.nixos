# AGENTS.md

## How to Work

- **Read before editing.** Inspect relevant files, types, callers, and tests first. Match idiomatic local conventions, but do not blindly copy obvious legacy workarounds or deprecated patterns—flag them if they block a clean fix.
- **Plan non-trivial changes.** Before editing 3+ files or changing interfaces/architecture, outline a brief plan (files, approach, edge cases, verification). For complex stateful or concurrent flows, map out the states and transitions explicitly before coding.
- **Keep diffs tightly scoped.** Make the smallest clean change that solves the task. Do not refactor unrelated code, reformat untouched lines, rename symbols, or add unrequested features.
- **Fix root causes, never paper over them.** Do not mask architectural or timing bugs with imperative timers (`setTimeout`, `sleep`, polling), broad `try/catch` blocks, silent fallbacks, or suppressed checks (`@ts-ignore`, `eslint-disable`, `noqa`, `#[allow(...)]`) unless explicitly justified.

## Guardrails & Comments

- **Prefer deterministic guardrails over prose.** When preventing a recurring bug or anti-pattern, prefer enforcing it in code (types, tests, lint rules with actionable error messages, API constraints) over adding instructions to markdown or comments.
- **Ban justification comments and comment slop.** Never write comments to excuse a workaround or narrate obvious code. Only comment non-obvious invariants or *why* constraints that cannot be expressed in code or types.
- **Do not over-rotate on one-off corrections.** Treat situational feedback as scoped to the task—do not encode one-off tweaks into rules/docs as permanent blanket constraints.

## When to Ask vs. Act

- **Act directly** on implementation details, clear bug fixes, targeted tests, and refactors strictly required by the task.
- **Pause and ask first** before:
  - Making breaking API, CLI, or schema changes
  - Adding new third-party dependencies
  - Changing security, auth, permissions, or billing logic when intent is unclear
  - Running destructive or irreversible commands
- **Do not guess silently on high-impact ambiguity.** If multiple valid interpretations materially change behavior, state the options briefly with your recommendation.

## Code Standards

- Prefer simple, explicit, readable code over clever abstractions or nuance-heavy primitives; do not generalize for hypothetical future needs.
- Validate inputs and handle errors at boundaries (I/O, user input, external APIs); fail fast with actionable error messages instead of swallowing failures.
- Preserve type safety and existing public contracts unless the task explicitly changes them.
- Never hardcode secrets, tokens, credentials, or machine-specific paths.

## Environment & Tooling

- Running on NixOS. When a CLI tool is missing, use `nix-shell -p <package> --run '...'`. Never run `nh os switch` or `nixos-rebuild` unless explicitly prompted.
- JavaScript/TypeScript: default to `bun` unless the project already has `package-lock.json`, `yarn.lock`, or `pnpm-lock.yaml`.
- Add dependencies via the project's package manager (`cargo add`, `bun add`, `uv add`, `go get`) rather than hand-editing manifests when the tool supports it.
- Avoid useless tests of language features, trivial wrappers, or third-party library behavior.

## Verification & Debugging

- **Reproduce first.** For bug fixes, identify or write a failing test/repro before changing implementation when practical.
- **Verify every change at runtime.** Run the narrowest relevant tests, typechecks, linters, and—where tooling allows—the actual app/CLI after editing, then broader checks for cross-cutting changes.
- **Keep tests honest.** Never weaken assertions, skip failing tests, or mock away the behavior under test just to get a green run.
- **Stop thrashing.** If an approach fails 2–3 times, stop, re-read the full error output and source code, and re-verify your assumptions instead of making speculative micro-edits.

## Git & Workspace Hygiene

- Never revert, overwrite, or discard uncommitted changes you did not make.
- Never force-push, rewrite shared history, or bypass hooks (`--no-verify`) unless explicitly instructed.
- Review your diff before finishing to ensure no debug logs, stray files, or unintended edits remain.

## Reporting

- Be concise and direct.
- Only claim a build, lint, or test passed if you actually ran it *after your final edit*. Explicitly call out anything not verified.
- Provide concrete verification artifacts when relevant (exact commands run and outcomes, screenshots, or state diagrams), followed by any assumptions, trade-offs, or follow-ups.

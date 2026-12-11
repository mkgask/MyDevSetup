# Decision Record: dev-tools-017-language-tool-modes

## Metadata
- Created At: 2026-12-12
- Scope: Separate language-tool installation from project initialization in `language-tools.sh`

## Notes
- This file is append-only discussion history.
- Do not add mutable tracking fields here (status, remaining work, open action items).
- Do not keep open-question backlogs here. If clarification is needed, ask in chat and append the resolved facts.
- If a fact becomes a binding implementation constraint, promote it to DECISIONS.yml.
- Keep each entry as short as the discussion allows.
- Evidence and detailed promotion metadata are optional; omit them when the entry stays clear without them.

Record boundary guidance:
- Keep one record focused on one cohesive decision theme. If an independent question, component, or follow-up appears, start a new `discussion-id` instead of extending unrelated history. Mention the prior record in `Evidence / references` when the new discussion continues from it.
- Use a practical reviewability signal: when a record reaches roughly 10 entries or 1,000 words, close it at a natural boundary and continue in a new record with a new `discussion-id`. This is a heuristic, not a hard parser-enforced limit; stay in the current record only when the next same-theme entry remains concise and reviewable.

Append rules:
- Append at EOF only; do not edit earlier sections.
- Do not add status tracking or remaining-work items.

## Entry List

### Entry 0001 (2026-12-12T02:50:32+09:00)
- Why now: `language-tools.sh` currently treats each tool argument as an installation request, while the user wants tool installation separated from TypeScript project initialization.
- Broad-scan findings:
  - The active parent decision `installer-011-26-project-language-tool-setup` keeps this helper independent from `dev-tools.sh` and leaves concrete package-manager behavior open. Its ShellCheck sub-decisions already define installation and metadata-update behavior.
  - `install shell` currently installs or reuses ShellCheck, updates the helper-local `.gitignore` when appropriate, and records the command in the managed AGENTS.md block. The user confirmed these existing effects should remain under installation; ShellCheck needs no initialization mode.
  - `dev-tools.sh` has distinct `install` and `init` responsibilities. Its initialization does not install missing tools, and it also handles AI-oriented tools that are outside this helper's scope.
  - `install.sh` deploys `language-tools.sh` but does not execute it. The README and focused tests still use the old `language-tools.sh shell` form.
  - Existing decisions and records do not define a pnpm or TypeScript workflow. Node.js is already a shared tool managed by `dev-tools.sh`; automatically installing Node here would cross the existing responsibility boundary.
- Focus areas:
  - Make `install` and `init` explicit modes, with a tool required after the mode; the user confirmed the old shorthand is not needed.
  - Preserve the current ShellCheck installation behavior as `install shell`, and reject `init shell`.
  - Define `install ts` as making pnpm available without installing Node.js, and define `init ts` as the project-level pnpm/TypeScript setup.
  - Keep project initialization repeatable and avoid overwriting an existing package manifest or TypeScript configuration.
  - Update the focused tests and user-facing README examples while leaving installer deployment and automatic execution unchanged.
- Explicit exclusions: No changes to `first-setup.sh`, `dev-tools.sh`, or `install.sh`; no automatic helper execution; no Node.js runtime installation; no ShellCheck initialization; no project-wide lint, test, or build; no additional language targets in this increment.
- Findings / trade-offs: The user clarified that `pnpm_and_ts_workflow` means pnpm, that TypeScript initialization should run `pnpm init` and `npx tsc --init`, and that existing files should be preserved and operations made idempotent. To make the requested local `npx tsc` resolve to the TypeScript compiler, the candidate also ensures TypeScript is a project dev dependency. The candidate pnpm installation route is `npm install --global pnpm` when pnpm is absent; this requires an already available Node/npm installation and does not pin pnpm's version.
- Candidate direction:
  - Accept `language-tools.sh install <tool...>` and `language-tools.sh init <tool...>` only. Validate every tool/mode combination before side effects; no arguments print Usage without setup.
  - `install shell` retains its existing pinned local-first ShellCheck behavior, allowed global fallback, `.gitignore` update, and AGENTS.md update. `init shell` fails explicitly.
  - `install ts` reuses a working `pnpm` or installs it with `npm install --global pnpm`; it fails clearly if pnpm is missing and npm is unavailable or the install command fails. It does not install Node.js or use an OS package manager.
  - `init ts` requires pnpm. It runs `pnpm init` only when `package.json` is absent, ensures `typescript` is available as a dev dependency, and runs `npx tsc --init` only when `tsconfig.json` is absent. Existing project files are preserved; initialization should be idempotent. A project already managed by a different package manager should fail before writing pnpm state rather than silently create competing lockfiles.
- Current conclusion: Adopt explicit install/init modes. Keep ShellCheck's existing behavior solely under install. Use pnpm installation and a guarded, repeatable TypeScript initialization flow for `ts`; do not install Node.js or overwrite existing project configuration.
- Next validation target: Confirm this direction stays within `installer-011-26`'s OS-package and helper-independence boundaries; confirm `init` never installs pnpm; verify the local TypeScript dependency makes `npx tsc --init` reliable; verify existing manifests/configuration and other package-manager state are not overwritten or mixed; confirm invalid tool/mode pairs fail before side effects and that documentation/tests describe the exact new syntax. Promote the changed parent/ShellCheck command contracts and the TypeScript workflow only after this validation.
- Promotion to DECISIONS.yml: pending
- Evidence / references: `DECISIONS.yml` (`installer-011-26-project-language-tool-setup`, `installer-011-26-1-shellcheck-installation`, `installer-011-26-2-shellcheck-agents-guidance`, `installer-011-26-3-shellcheck-gitignore`, `installer-011-15-mode-selection`, `installer-011-16-project-init-scope`); `records/dev-tools-011-project-language-tool-setup.md`; `records/dev-tools-012-shellcheck-project-tool-setup.md`; `templates/language-tools.sh`; `templates/dev-tools.sh`; `install.sh`; `README.md`; `tests/language-tools.test.sh`; user clarification in this discussion

### Entry 0002 (2026-12-12T02:50:32+09:00)
- Why now: Validate the proposed command and TypeScript contracts against the active decisions before promotion.
- Landscape and focus validation: PASS. The scan covered the independent helper deployment, ShellCheck installation and metadata behavior, shared-tool installation versus project initialization, README/tests, and the active project-language boundary. The selected scope follows the user's explicit split and preserves unrelated installer, runtime, and AI-tool flows.
- Directional fit: PASS. Explicit `install` / `init` stages let `install ts` provision pnpm separately from `init ts` project setup; keeping ShellCheck under `install shell` matches the user's clarification and preserves its current guidance/ignore behavior.
- Contract fit: PASS. npm-global pnpm installation is a tool-specific package install, not an OS package or Node.js runtime install. Requiring pnpm for `init ts` preserves the install/init separation. Existing package-manager markers must be checked before writing pnpm project state; existing `package.json` and `tsconfig.json` are not recreated.
- Hidden bindings and ownership: The mode syntax and failure-before-side-effects rule need an explicit mode-contract sub-decision. The pnpm install route, TypeScript dependency requirement, conditional `pnpm init` / `npx tsc --init`, idempotence, and package-manager conflict failure need a TypeScript sub-decision. ShellCheck's three active sub-decisions must use the new `install shell` spelling. `README.md` remains usage documentation; no duplicate implementation contract is needed there. `installer-011-15-mode-selection` and `installer-011-16-project-init-scope` remain unchanged because they govern `dev-tools.sh`.
- Current conclusion: Discussion validation passes. Promote the language-tool parent and the affected ShellCheck child contracts, add a mode-contract child and a TypeScript install/init child, then begin implementation.
- Promotion to DECISIONS.yml: ready -> `installer-011-26-project-language-tool-setup`, `installer-011-26-1-shellcheck-installation`, `installer-011-26-2-shellcheck-agents-guidance`, `installer-011-26-3-shellcheck-gitignore`, `installer-011-26-4-language-tool-modes`, `installer-011-26-5-typescript-setup`
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-011-project-language-tool-setup.md`; `records/dev-tools-012-shellcheck-project-tool-setup.md`; `templates/language-tools.sh`; `templates/dev-tools.sh`; `install.sh`; `README.md`; `tests/language-tools.test.sh`; user clarification in this discussion

### Entry 0003 (2026-12-12T03:11:50+09:00)
- Why now: Record implementation and closeout validation for the promoted language-tool decisions.
- Implementation outcome: `language-tools.sh` now requires explicit `install` or `init` modes. ShellCheck remains install-only; TypeScript tool installation and pnpm-based project initialization are separate, guarded operations. Existing project configuration is preserved, and README usage/prerequisites and focused regression tests match the new interface.
- Validation: PASS — `bash tests/language-tools.test.sh` (25 tests), `bash -n templates/language-tools.sh tests/language-tools.test.sh`, `templates/bin/shellcheck --severity=warning templates/language-tools.sh tests/language-tools.test.sh`, and `git diff --check`.
- Validation limitation: No live global pnpm installation or network fetch was attempted; installation command behavior is covered by command mocks.
- New binding constraints: None.
- Evidence / references: `DECISIONS.yml`; `README.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`.

# Decision Record: dev-tools-019-typescript-workspace-bootstrap

## Metadata
- Created At: 2026-12-12
- Scope: Finalize the pnpm workspace, TypeScript, and Vitest bootstrap for root and child targets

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

### Entry 0001 (2026-12-12T17:14:58+09:00)
- Why now: The prior discussion, `dev-tools-018-typescript-monorepo-init`, exceeded the record's reviewability guideline while the user finalized the workspace and tooling defaults needed for implementation.
- Broad-scan findings:
  - The active language-tool decisions `installer-011-26-4-language-tool-modes` and `installer-011-26-5-typescript-setup` are in discussion. The current helper accepts only `init ts` in the working directory and uses `pnpm init`; it has no target path, workspace creation, shared config, or test setup.
  - pnpm workspaces require `pnpm-workspace.yaml`; the chosen default patterns `apps/*` and `packages/*` cover the user's `apps/web` example. Existing workspace configuration must be preserved and a target outside its patterns rejected.
  - The user selected a root `tsconfig.base.json` rather than an internal config package, and the same development dependency set for root and each child target: `typescript`, `@types/node`, `vitest`, `happy-dom`, and `@vitest/coverage-v8`.
  - TypeScript 6 defaults `compilerOptions.types` to an empty list. Newly generated TypeScript configs therefore need `"types": ["node"]` for the selected `@types/node` package to provide Node globals. New configs also use `noEmit: true` and extend the root base; existing config files are preserved.
  - `npm init --yes` is non-interactive. For a newly created workspace-root manifest, the user chose `private: true`; existing manifests and child manifests are not modified for this setting.
  - npm's generated `test` placeholder exits with an error. The user chose to replace only that exact placeholder with Vitest and add missing scripts. Vitest remains in its default Node environment; DOM tests opt into `happy-dom` per test file. Do not generate a Vitest config by default.
- Focus areas:
  - Define exact argument/path and workspace-root behavior.
  - Make workspace and TypeScript config creation idempotent and preserve user files.
  - Add the selected development dependencies and test scripts to root and child packages.
  - Retain the existing pnpm prerequisite, package-manager conflict checks, and explicit failures.
- Candidate direction:
  - Accept `init ts [path]`; omitted path targets the current directory and a relative path is resolved from it. Create a missing target directory.
  - If the workspace file is absent, create it with `apps/*` and `packages/*`. Preserve an existing file and reject targets not covered by its package patterns.
  - Create root `tsconfig.base.json` only if absent. Every newly created target `tsconfig.json` extends it and has `noEmit: true` and `types: ["node"]`; preserve existing configs.
  - In each target, ensure the selected five packages are dev dependencies. Add `test: "vitest run"`, `test:watch: "vitest"`, and `test:coverage: "vitest run --coverage"` only when missing; replace `test` only when it exactly matches npm's generated placeholder. Preserve other scripts.
  - Use `npm init --init-private --yes` only when the workspace-root manifest is absent; use `npm init --yes` for a missing child manifest. Existing pnpm is required for project dependency installation.
  - Do not generate framework-specific dev-server scripts, Vitest configuration, TypeScript project references, or compiler options beyond the selected shared settings.
- Current conclusion: The root/child behavior, workspace patterns, shared config, dependency bundle, npm manifest behavior, and Vitest script/environment behavior are selected and ready for decision validation and promotion.
- Next validation target: Confirm the exact CLI/path contract fits the active mode decision; verify the default workspace patterns and TypeScript inheritance are sufficient; keep user-owned workspace/config/scripts unchanged except for explicit missing-item additions and the npm placeholder replacement; then promote before implementation.
- Promotion to DECISIONS.yml: pending validation; expected targets are `installer-011-26-4-language-tool-modes`, `installer-011-26-5-typescript-setup`, and a new monorepo-specific sub-decision.
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-018-typescript-monorepo-init.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [pnpm workspaces](https://pnpm.io/10.x/workspaces); [pnpm-workspace.yaml](https://pnpm.io/10.x/pnpm-workspace_yaml); [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [Vitest environments](https://vitest.dev/config/environment); [Vitest CLI](https://vitest.dev/guide/cli).

### Entry 0002 (2026-12-12T17:15:55+09:00)
- Why now: Validate the user's final selections against the existing language-tool and package-manager boundaries before promotion.
- Landscape and focus validation: PASS. The scan covers the helper interface and tests, prior decisions/records, pnpm workspace file requirements, npm init behavior, TypeScript 6 type inclusion and `noEmit`, and Vitest scripts/environments.
- Directional fit: PASS. The root and child targets receive the same explicit TypeScript/test baseline while shared configuration and workspace membership remain rooted centrally.
- Contract fit: PASS. `init` still requires existing pnpm; existing workspace/config/package files are preserved; conflicts remain explicit; only missing dependencies/scripts are added, except the exact npm-generated test placeholder is replaced as approved. Framework dev-server generation and TypeScript project references remain out of scope.
- Hidden bindings and ownership: Promote CLI/path syntax to `installer-011-26-4-language-tool-modes`, keep generic pnpm/TypeScript behavior under `installer-011-26-5-typescript-setup`, and add a focused monorepo bootstrap child decision for workspace patterns, root base config, dependencies, and Vitest script behavior. README content is explanatory, not a second decision contract.
- Current conclusion: PASS. The selected direction is complete enough to implement. All user-facing defaults and preservation/failure behavior are explicit.
- Promotion to DECISIONS.yml: update `installer-011-26-4-language-tool-modes` and `installer-011-26-5-typescript-setup`; add `installer-011-26-6-typescript-workspace-bootstrap`.
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-018-typescript-monorepo-init.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [pnpm workspaces](https://pnpm.io/10.x/workspaces); [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [Vitest environments](https://vitest.dev/config/environment); `git diff --check`.

## Append Template (Copy and Append at EOF)

### Entry {next-sequence} ({timestamp})
- Why now:
- Findings / trade-offs:
- Current conclusion:
- Promotion to DECISIONS.yml:
- Evidence / references (optional):

### Entry 0003 (2026-12-12T17:34:56+09:00)
- Why now: Implement the validated TypeScript workspace bootstrap for root and child targets.
- Findings / trade-offs:
  - `language-tools.sh init ts [path]` now resolves the target from the current directory, detects the nearest workspace root, creates missing targets and default workspace metadata, and rejects targets outside the workspace.
  - Workspace membership is checked with pnpm's path filter and `--fail-if-no-match` before npm initialization or dependency changes. A temporary manifest is removed after validating targets that do not yet have a `package.json`.
  - Missing root and target TypeScript configs are generated with `noEmit: true` and `types: ["node"]`; target configs extend the shared root config. Each target gets the selected development dependencies and Vitest scripts, while existing configs and non-placeholder scripts are preserved.
  - Root manifests use private npm initialization, child manifests use regular npm initialization, and package-manager conflicts are rejected before workspace or dependency changes.
  - Validation passed: 32 language-tools tests, 18 installer integration tests, ShellCheck at warning severity, Bash syntax checks, and `git diff --check`. Real pnpm filtering was verified in a temporary workspace without a root manifest, and npm root/child initialization defaults were checked without installing packages.
- Current conclusion: The implementation matches the selected root/child bootstrap contract and introduces no additional binding constraints.
- Promotion to DECISIONS.yml: No additional decision changes were required; the implementation remains within `installer-011-26-4-language-tool-modes`, `installer-011-26-5-typescript-setup`, and `installer-011-26-6-typescript-workspace-bootstrap`.
- Evidence / references: `DECISIONS.yml`; `README.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; `tests/install.test.sh`; `bash tests/language-tools.test.sh`; `bash tests/install.test.sh`; `templates/bin/shellcheck --severity=warning`; `bash -n`; `git diff --check`; [pnpm filtering](https://pnpm.io/10.x/filtering); [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/).

### Entry 0004 (2026-12-12T23:19:51+09:00)
- Why now: Investigate the Bash syntax error reported while running `init ts`.
- Findings / trade-offs:
  - The failure was in the helper source, not the invocation: duplicated and incomplete code blocks made Bash parse JavaScript as shell and left the TypeScript initialization and CLI dispatch blocks inconsistent.
  - Related duplicate fragments in the language-tools tests and decision file were removed, restoring the promoted contract and valid YAML without changing its active constraints.
  - Added an explicit `bash -n` regression test for the helper template.
  - Validation passed: 33 language-tools tests, 18 installer tests, ShellCheck at warning severity, Bash syntax checks, decision YAML parsing, and `git diff --check`.
- Current conclusion: The helper again parses and passes the root/child bootstrap and installer checks; no new binding constraints were introduced.
- Promotion to DECISIONS.yml: No new decision changes. The existing language-tool and TypeScript workspace decisions remain implementation approved.
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; `tests/install.test.sh`; `bash -n templates/language-tools.sh`; `bash -n tests/language-tools.test.sh`; `templates/bin/shellcheck --severity=warning templates/language-tools.sh tests/language-tools.test.sh`; `bash tests/language-tools.test.sh`; `bash tests/install.test.sh`; `ruby -e 'require "yaml"; YAML.load_file("DECISIONS.yml", aliases: true)'`; `git diff --check`.

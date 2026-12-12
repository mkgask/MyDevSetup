# Decision Record: dev-tools-018-typescript-monorepo-init

## Metadata
- Created At: 2026-12-12
- Scope: Separate minimum pnpm workspace-root setup from TypeScript child-app setup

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

### Entry 0001 (2026-12-12T14:25:11+09:00)
- Why now: The user wants to establish the minimum TypeScript setup for a pnpm monorepo root separately from a child app such as `apps/web`, before choosing or implementing a target-directory interface.
- Broad-scan findings:
  - The active language-tool decisions (`installer-011-26-project-language-tool-setup`, `installer-011-26-4-language-tool-modes`, `installer-011-26-5-typescript-setup`) are implementation-approved. Their linked discussion is `records/dev-tools-017-language-tool-modes.md`.
  - `init ts` currently operates in the current working directory. It creates `package.json` when absent, adds TypeScript as a dev dependency, makes the local compiler available, and creates `tsconfig.json` when absent. In a directory containing `pnpm-workspace.yaml`, it adds TypeScript at the workspace root. It does not create workspace metadata, distinguish root from child setup, or accept a target path; the current CLI treats `apps/web` as another tool argument and rejects it.
  - The repository has no package manifest, pnpm workspace, or TypeScript config from which to copy a monorepo convention.
  - pnpm requires `pnpm-workspace.yaml` at the workspace root. Its `packages` globs define member directories; the root is always included, and omitting `packages` leaves only the root package. This means the root setup cannot safely guess project globs without a convention or user choice.
  - TypeScript project references are a separate layer from pnpm workspace membership. They are useful for coordinated/incremental builds and require referenced projects to use `composite`; they are not necessary just to make apps workspace packages. A shared base config can be considered independently.
- Focus areas:
  - Define root workspace metadata versus child-app package and compiler setup.
  - Decide whether the root owns TypeScript tooling/configuration or only workspace coordination.
  - Define how a child target is selected and whether the tool may create a missing directory or modify workspace globs.
  - Keep framework-specific app scaffolding out of a generic TypeScript initializer unless a framework is selected.
- Findings / trade-offs:
  - A practical root baseline is a private root `package.json` plus `pnpm-workspace.yaml` with explicit package patterns. Root TypeScript dependency and root `tsconfig.json` are only needed if the root itself runs TypeScript commands or coordinates project-reference builds. A `tsconfig.base.json` is useful when children share compiler options but is not required for workspace membership.
  - A child app should own its `package.json`, TypeScript dev dependency, and app-specific `tsconfig.json`; it may extend a shared root config. The workspace root must already include the child path. A web framework, bundler, framework scripts, lint, test, and project references are not universal TypeScript minimums.
  - The user-facing positional form `init ts apps/web` is understandable, but the current grammar reserves all post-mode arguments for tool names. A positional target therefore needs an explicit CLI contract; a `--path` option is less ambiguous but differs from the proposed shorthand.
- Candidate direction:
  - Treat root setup as pnpm workspace setup, not as `npx tsc --init` at the repository root by default. Require or create explicit workspace package patterns; make the root private unless it is intentionally publishable. Avoid a root TypeScript dependency/config unless root commands need it.
  - Treat child setup as a package-local TypeScript setup inside an existing workspace member: add or preserve its manifest, ensure TypeScript is a dev dependency there, and create an app-appropriate config only when absent. Do not silently rewrite an existing workspace definition.
  - Defer TypeScript project references until the user wants `tsc -b` orchestration or cross-package build boundaries. Defer framework scaffolding until the web framework is known.
  - Keep this direction non-binding until workspace globs, path creation behavior, and whether root-level shared TypeScript config is wanted are confirmed.
- Current conclusion: Root and child initialization need distinct responsibilities. The likely minimum is workspace metadata at the root and package-local TypeScript setup in each app; generic root `tsconfig.json`, project references, and framework scaffolding are not prerequisites. CLI/path and workspace-pattern choices remain open for validation and user confirmation.
- Next validation target: Confirm the proposed separation fits the approved TypeScript setup contract without silently changing existing package-manager state; validate workspace globs and child membership behavior against pnpm; decide how root/private/package config and child dependency/config ownership should behave; confirm the target-path syntax and missing-directory policy before promoting any change.
- Promotion to DECISIONS.yml: pending user confirmation
- Evidence / references: `DECISIONS.yml` (`installer-011-26-project-language-tool-setup`, `installer-011-26-4-language-tool-modes`, `installer-011-26-5-typescript-setup`); `records/dev-tools-017-language-tool-modes.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; `README.md`; [pnpm Workspaces](https://pnpm.io/workspaces); [pnpm-workspace.yaml](https://pnpm.io/10.x/pnpm-workspace_yaml); [TypeScript Project References](https://www.typescriptlang.org/docs/handbook/project-references.html).

### Entry 0002 (2026-12-12T14:42:03+09:00)
- Why now: Validate the proposed root/child split against the active TypeScript and CLI contracts before any promotion.
- Landscape and focus validation: PASS. The scan covered the current helper and tests, its README contract, the prior language-tool decision record, pnpm's workspace requirements, and TypeScript's project-reference behavior. Narrowing to workspace ownership, child-package setup, and target-path semantics follows directly from the requested root-versus-app distinction.
- Directional fit: PASS at the conceptual level. Separate workspace-root coordination from package-local TypeScript setup serves the request and avoids treating every monorepo root as a compilable TypeScript project.
- Contract fit: The candidate preserves the existing ban on installing pnpm during `init`, package-manager conflict checks, and safe handling of existing manifests/configs. It expands the current `init ts` contract and changes the CLI grammar, so `installer-011-26-5-typescript-setup` and `installer-011-26-4-language-tool-modes` are the likely promotion targets after details are confirmed.
- Hidden bindings and ownership: Workspace package globs, whether a target directory may be created, root `private`/TypeScript dependency ownership, shared config versus project references, and positional versus flag-based target syntax all constrain implementation. No framework-specific scaffold should be specified without selecting a framework; the README should explain usage after the behavior is decided rather than duplicate the decision contract.
- Current conclusion: The conceptual split is validated, but the operational direction is not ready for promotion. Confirm the workspace patterns and child-directory policy, and whether to defer shared TypeScript config/project references; then promote the CLI and TypeScript contract changes.
- Promotion to DECISIONS.yml: pending user confirmation; likely updates are `installer-011-26-4-language-tool-modes` and `installer-011-26-5-typescript-setup`.
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-017-language-tool-modes.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [pnpm Workspaces](https://pnpm.io/workspaces); [TypeScript Project References](https://www.typescriptlang.org/docs/handbook/project-references.html).

### Entry 0003 (2026-12-12T16:34:26+09:00)
- Why now: The user clarified that root scripts/dev servers also need TypeScript and proposed idempotently creating missing target directories, manifests, configs, and common development dependencies.
- Findings / trade-offs:
  - The root should be treated as a TypeScript target, not only a workspace coordinator. The user prefers `init ts [path]` to create the directory when absent, initialize a missing manifest with npm, and run `npx tsc --init` only when `tsconfig.json` is absent.
  - Plain `npm init` prompts interactively. The script-safe equivalent is `npm init --yes`; preserve existing manifests and configs as required by the approved TypeScript decision. Setting `noEmit: true` in a newly generated config matches type-check-only/transpiler-based workflows and prevents compiler output, but can conflict with workflows that expect `tsc` to emit build artifacts.
  - `typescript` is the core TypeScript dependency for each target. `@types/node` is useful for root tooling and Node-based config files but is not intrinsically required by every browser-only package.
  - `@workspace/typescript-config@workspace:*` requires a local workspace package with that exact name and a workspace definition that includes it; the user’s `worksppace:*` appears to be a spelling error for `workspace:*`. A root `tsconfig.base.json` is a simpler alternative if a separate config package is not needed.
  - Vitest is a test runner, `happy-dom` is only needed for browser-like DOM tests, and `@vitest/coverage-v8` is needed for V8 coverage. These are a test-stack choice rather than TypeScript prerequisites; Vitest defaults to a Node environment.
- Focus areas:
  - Promote the confirmed ensure-if-missing behavior and root inclusion without prematurely choosing workspace globs or framework scaffolding.
  - Resolve whether a shared config is a root config file or a generated workspace package.
  - Decide whether Vitest dependencies belong to every target, only application targets, or remain optional.
  - Confirm `noEmit` applies to newly generated configs only, preserving existing configs.
- Candidate direction:
  - Accept `init ts [path]`, with omitted path targeting the current directory and a relative path resolved from the current directory. Create a missing target directory.
  - For every target, including the root, create a missing `package.json` with non-interactive `npm init --yes`, ensure TypeScript tooling is present, and run `npx tsc --init` only when `tsconfig.json` is absent. Do not overwrite existing project files.
  - Set `noEmit: true` in newly generated TypeScript configs; preserve existing configs unchanged.
  - Treat TypeScript tooling and optional test tooling as separate sets. Resolve the shared-config package only after establishing its package directory and workspace membership.
- Current conclusion: Root inclusion and idempotent creation are sufficiently clear to promote. Workspace globs, shared-config packaging, the exact common dependency set, test dependencies, and `noEmit` behavior for existing configs still need confirmation before the full TypeScript setup contract is implementable.
- Next validation target: Confirm the target-path grammar and workspace-root behavior; select package globs and whether the shared config is a package or root config; define which dependencies apply to root versus application targets; and confirm `noEmit` on generated configs while preserving existing ones.
- Promotion to DECISIONS.yml: candidate updates to `installer-011-26-4-language-tool-modes` and `installer-011-26-5-typescript-setup`; promote only the confirmed target/path and ensure-if-missing contract before implementation.
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v7/commands/npm-init/); [pnpm Workspaces](https://pnpm.io/10.x/workspaces); [pnpm-workspace.yaml](https://pnpm.io/10.x/pnpm-workspace_yaml); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [Vitest environments](https://vitest.dev/config/environment).

### Entry 0004 (2026-12-12T16:46:18+09:00)
- Why now: Validate the user's clarified root/child behavior before promoting the independently clear portion of the contract.
- Landscape and focus validation: PASS. The validation included the current CLI grammar and implementation, the focused regression tests and README, the approved mode/TypeScript decisions, and official npm, pnpm, TypeScript, and Vitest documentation.
- Directional fit: PASS for the confirmed scope. Treating the root and child targets alike, creating missing target directories and project files, and adding a target-path argument addresses the requested monorepo workflows.
- Contract fit: PASS if `init` continues to require existing pnpm, retains foreign-package-manager checks, and preserves existing files. `npm init --yes` is the non-interactive form; it changes only a missing manifest. `noEmit: true` is appropriate for newly generated type-check/transpiler-driven configs; existing configs remain untouched.
- Hidden bindings and ownership: Update `installer-011-26-4-language-tool-modes` for the optional `ts` path and `installer-011-26-5-typescript-setup` for root inclusion and idempotent creation. The exact workspace globs, shared-config package versus root base file, `@types/node` scope, and test dependency bundle remain unresolved and must not be embedded as assumptions. README changes should be explanatory only.
- Current conclusion: Promote the explicit target/path and ensure-if-missing contract, including TypeScript on the root and generated-config `noEmit: true`. Do not begin implementation until workspace behavior and dependency/config ownership are confirmed.
- Promotion to DECISIONS.yml: validated for `installer-011-26-4-language-tool-modes` and `installer-011-26-5-typescript-setup`; leave workspace patterns, shared config, and test-stack decisions pending.
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v7/commands/npm-init/); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [pnpm Workspaces](https://pnpm.io/10.x/workspaces); [Vitest environments](https://vitest.dev/config/environment).

### Entry 0005 (2026-12-12T16:52:27+09:00)
- Why now: The user selected the default pnpm workspace globs, a root tsconfig base file, Node typings and the full Vitest dependency bundle for every target.
- Findings / trade-offs:
  - If absent, create `pnpm-workspace.yaml` with `apps/*` and `packages/*`; preserve an existing workspace file and reject a target outside its declared patterns.
  - Use root `tsconfig.base.json`, not an `@workspace/typescript-config` package. Install `typescript`, `@types/node`, `vitest`, `happy-dom`, and `@vitest/coverage-v8` in each initialized target.
  - TypeScript 6 defaults `compilerOptions.types` to an empty list, so adding `@types/node` alone does not expose Node globals. Newly generated configs must explicitly include `"types": ["node"]` and extend the shared root config; existing configs remain untouched.
  - Vitest defaults to the Node environment; installing `happy-dom` does not activate it. Tests need a config or per-file environment annotation to use the DOM environment.
  - Current npm documentation shows `npm init --yes` creates a placeholder `test` script that exits with an error. Whether initialization should wire Vitest scripts/configuration, and whether a newly created workspace-root manifest should be private, remain unconfirmed.
- Focus areas:
  - Translate the selected workspace, shared-config, and dependency choices into idempotent project files and package commands.
  - Resolve the private-root default and whether Vitest dependencies should be wired into scripts/config or only installed.
- Candidate direction:
  - Preserve existing `pnpm-workspace.yaml` and `tsconfig.base.json`; create only missing files.
  - Generate root/shared TypeScript options with `noEmit: true` and Node typings; newly generated target `tsconfig.json` files extend that base and explicitly include Node types.
  - Add the selected dependency bundle as dev dependencies in root and child targets, while preserving all existing declared dependencies and configs.
- Current conclusion: The workspace globs, shared-config shape, Node typings, and test dependencies are now selected. Final setup behavior still needs a decision on root `private` and whether to add Vitest scripts / config; do not infer these from dependency installation alone.
- Next validation target: Confirm how to handle the `npm init --yes` test placeholder, whether to create test scripts/config and activate `happy-dom`, and whether a newly created workspace-root package should be private.
- Promotion to DECISIONS.yml: pending validation of the full dependency/workspace contract and the remaining package/test behavior.
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [pnpm workspaces](https://pnpm.io/10.x/workspaces); [Vitest environments](https://vitest.dev/config/environment); [Vitest CLI](https://vitest.dev/guide/cli).

### Entry 0006 (2026-12-12T17:06:05+09:00)
- Why now: Validate the user's selected workspace/config/dependency defaults before finalizing package creation and test-runner behavior.
- Landscape and focus validation: PASS. The reviewed landscape includes the current helper and tests, active language-tool decisions, pnpm workspace rules, npm's non-interactive init behavior, TypeScript 6 type inclusion, `noEmit`, and Vitest's default/test environments.
- Directional fit: PASS. The selected defaults support the requested root and child TypeScript workflows without introducing an internal config package or changing existing workspace/config files.
- Contract fit: PASS for the selected setup when new files are created only when absent, pnpm remains required for dependency installation, package-manager conflicts are checked at root and target, and new TypeScript configs extend the shared root config with `noEmit: true` and Node typings.
- Hidden bindings and ownership: `installer-011-26-4-language-tool-modes` and `installer-011-26-5-typescript-setup` remain the canonical owners. `README.md` should describe invocation and dependencies only. The npm-generated placeholder `test` script and the root `private` flag are still open; Vitest config behavior must not be inferred solely from installed packages.
- Current conclusion: The selected workspace patterns, root `tsconfig.base.json`, and full dependency bundle are validated. Confirm root package privacy and whether to wire Vitest scripts/config before promotion of the complete contract and implementation.
- Promotion to DECISIONS.yml: pending final confirmation; intended targets are `installer-011-26-4-language-tool-modes` and `installer-011-26-5-typescript-setup`.
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [pnpm workspaces](https://pnpm.io/10.x/workspaces); [Vitest environments](https://vitest.dev/config/environment); [Vitest CLI](https://vitest.dev/guide/cli).

## Append Template (Copy and Append at EOF)

### Entry {next-sequence} ({timestamp})
- Why now:
- Findings / trade-offs:
- Current conclusion:
- Promotion to DECISIONS.yml:
- Evidence / references (optional):

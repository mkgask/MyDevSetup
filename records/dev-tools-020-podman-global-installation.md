# Decision Record: dev-tools-020-podman-global-installation

## Metadata
- Created At: 2026-12-24
- Scope: Add Podman to the optional development-tool installer with global package-manager routes

## Notes
- This file is append-only discussion history.
- Do not add mutable tracking fields here (status, remaining work, open action items).
- Do not keep open-question backlogs here. If clarification is needed, ask in chat and append the resolved facts.
- If a fact becomes a binding implementation constraint, promote it to DECISIONS.yml.
- Keep each entry as short as the discussion allows.
- Evidence and detailed promotion metadata are optional; omit them when the entry stays clear without them.

Record boundary guidance:
- Keep one record focused on one cohesive decision theme. If an independent question, component, or follow-up appears, start a new discussion ID instead of extending unrelated history. Mention the prior record in Evidence / references when the new discussion continues from it.
- Use a practical reviewability signal: when a record reaches roughly 10 entries or 1,000 words, close it at a natural boundary and continue in a new record with a new discussion ID. This is a heuristic, not a hard parser-enforced limit; stay in the current record only when the next same-theme entry remains concise and reviewable.

Append rules:
- Append at EOF only; do not edit earlier sections.
- Do not add status tracking or remaining-work items.

## Entry List

### Entry 0001 (2026-12-24)
- Why now: The user wants Podman to be available for global installation through the existing development-tools helper.
- Broad-scan findings:
  - `installer-011-optional-tool-installation` is implementation approved and defines the Linux/WSL optional-tool workflow; its current target order and command map omit Podman.
  - Global installs are restricted to `system`, `nix`, `brew`, `official`, and `uv-tool`. System, Nix, and Homebrew routes require explicit package mappings or read-only capability probes; Podman has no official installer mapping in the helper.
  - `templates/dev-tools.sh` provides the owning implementation path for target order, package mappings, route availability and planned commands, executable verification, and AGENTS.md synchronization. `tests/dev-tools.test.sh` already covers global route filtering, route mappings, dry-run commands, and verified tool recording.
  - `README.md` lists supported tools and package-manager routes, so adding a user-visible tool requires keeping that list aligned.
- Focus areas:
  - Add Podman as an optional CLI target, verify it with `podman --version`, and keep the normal install/status/AGENTS.md flow consistent.
  - Expose global installation only through the existing globally scoped routes that can install Podman: system package managers, Nix, and existing Homebrew. Keep route capability detection and dry-run behavior consistent with other tools.
  - Keep Podman's container runtime/configuration, machine setup, and project initialization out of scope; this request is about installing the CLI globally.
- Candidate direction: Add Podman to the optional tool inventory, with package mapping `podman` for supported system package managers, Nix, and Homebrew. Do not define an official installer. Preserve the existing route ordering, route probing, global-scope restrictions, command verification, AGENTS.md recording, and dry-run contracts.
- Current conclusion: The candidate fits the existing global-install model and appears bounded to the tool inventory, route mappings, tests, README, and decision contracts. Validate that adding a new target does not accidentally enable unsupported per-project routes or runtime initialization before promotion.
- Promotion to DECISIONS.yml: pending discussion-validation; expected targets are `installer-011-optional-tool-installation` and its relevant sub-decisions for tool order, installation backends, command verification, method selection, global scope, and dry-run preview.
- Next validation target: Confirm the landscape coverage is sufficient; ensure Podman receives only explicit, verified package-manager routes, remains global-capable without shell or manager configuration changes, and introduces no hidden init or runtime setup behavior. Then promote exact constraints before implementation.
- Evidence / references: `DECISIONS.yml` (`installer-011-optional-tool-installation`); `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `README.md`; `records/index.md`.

## Append Template (Copy and Append at EOF)

### Entry {next-sequence} ({timestamp})
- Why now:
- Findings / trade-offs:
- Current conclusion:
- Promotion to DECISIONS.yml:
- Evidence / references (optional):

### Entry 0002 (2026-12-24)
- Why now: Validate the Podman installation direction against the existing tool inventory, global scope, route detection, verification, and documentation contracts before promotion.
- Findings / trade-offs:
  - Landscape coverage is sufficient: the helper controls supported tools and routes; focused tests cover global filtering, mappings, planned commands, and AGENTS.md synchronization; README lists user-facing tools and invocation examples.
  - Existing global scope already admits system, Nix, and Homebrew, which can use explicit Podman package mapping. No official Podman installer is needed. Proto, mise, or asdf must remain subject to their existing identifier/build-mode or installed-plugin capability checks; global filtering must continue to exclude them.
  - Podman is a CLI install request, not approval to configure a container runtime, initialize Podman machine, change shell/manager configuration, or alter project files beyond the existing verified-tool AGENTS.md record.
- Landscape and focus validation: PASS. The broad scan covered active decisions, route implementation, global-scope constraints, focused tests, README, and record indexing; the narrowed implementation surface follows directly from those findings.
- Directional fit: PASS. Adding Podman as an optional CLI target with explicit global package-manager routes meets the request without changing the meaning of `--global` or inventing a separate installation workflow.
- Contract fit: PASS. System/Nix/Homebrew remain the global-capable Podman routes; other route candidates remain governed by existing capability contracts and are excluded by global filtering. Existing command verification, dry-run, AGENTS.md synchronization, and Linux/WSL boundaries remain in force. Runtime initialization and persistent configuration changes are out of scope.
- Hidden bindings and ownership: Promote the Podman target/order and `podman` command, explicit system/Nix/Homebrew mappings, global route allowlist behavior, and corresponding dry-run and README coverage under `installer-011-optional-tool-installation`. Keep rationale and scan history here; README remains explanatory.
- Current conclusion: PASS. Direction is sufficiently bounded and ready for decision promotion.
- Promotion to DECISIONS.yml: update `installer-011-optional-tool-installation`, `installer-011-1-tool-order-and-prompt`, `installer-011-2-installation-backends` with a Podman mapping sub-decision, `installer-011-3-command-and-version-contract`, `installer-011-6-agents-tool-record`, `installer-011-8-install-method-selection`, `installer-011-14-global-install-scope`, and `installer-011-21-dry-run-preview`.
- Evidence / references: `DECISIONS.yml`; `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `README.md`; `records/index.md`.

### Entry 0003 (2026-12-24)
- Why now: Complete decision promotion after discussion-validation passed and before implementation.
- Findings / trade-offs: The active contract now includes Podman in the optional tool order, defines its system/Nix/Homebrew package mappings and existing capability-checked proto/mise/asdf routes, verifies and records the `podman` command, and excludes Podman machine/runtime initialization. Podman global installation is limited to system, nix, and brew; official and uv-tool routes are not added.
- Current conclusion: Decision promotion is complete and implementation may begin within the recorded scope.
- Promotion to DECISIONS.yml: promoted -> `installer-011-optional-tool-installation`, `installer-011-1-tool-order-and-prompt`, `installer-011-2-installation-backends`, `installer-011-2-1-proto-prebuilt`, `installer-011-2-5-podman-installation-mapping`, `installer-011-3-command-and-version-contract`, `installer-011-4-third-party-cli-scope`, `installer-011-6-agents-tool-record`, `installer-011-8-install-method-selection`, `installer-011-14-global-install-scope`, `installer-011-21-dry-run-preview`.
- Evidence / references: `DECISIONS.yml`; `ruby -e 'require "yaml"; YAML.load_file("DECISIONS.yml", aliases: true)'`.

### Entry 0004 (2026-12-24)
- Why now: Record the implementation outcome and executable validation for the promoted Podman constraints.
- Findings / trade-offs:
  - `templates/dev-tools.sh` now includes Podman in tool detection and routes through the existing system, Nix, proto, mise, asdf, and Homebrew behavior using explicit mappings and existing read-only capability probes. Global filtering exposes only system, Nix, and Homebrew for Podman; no official installer or runtime initialization was added.
  - Focused tests cover supported package identifiers, route filtering, planned commands, Homebrew execution, status visibility, managed AGENTS.md recording, and the shifted tool-order prompts. README documents the Podman target and `install --global` usage.
  - Validation passed: 23 dev-tools tests, 18 installer integration tests, Bash syntax checks, ShellCheck at error severity, decision YAML parsing, and `git diff --check`. ShellCheck at warning severity reports existing warnings in the helper and test harness; no Podman-specific warning was reported.
- Current conclusion: The implementation matches the promoted scope. No new binding constraints or unresolved blockers were discovered.
- Promotion to DECISIONS.yml: No additional decision changes; finalize the promoted Podman decisions as implementation approved.
- Evidence / references: `DECISIONS.yml`; `README.md`; `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `tests/install.test.sh`; `bash tests/dev-tools.test.sh`; `bash tests/install.test.sh`; `bash -n templates/dev-tools.sh tests/dev-tools.test.sh`; `templates/bin/shellcheck --severity=error templates/dev-tools.sh tests/dev-tools.test.sh`; `ruby -e 'require "yaml"; YAML.load_file("DECISIONS.yml", aliases: true)'`; `git diff --check`.
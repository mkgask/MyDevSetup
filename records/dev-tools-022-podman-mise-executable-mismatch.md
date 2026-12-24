# Decision Record: dev-tools-022-podman-mise-executable-mismatch

## Metadata
- Created At: 2026-12-24
- Scope: Prevent mise from offering a Podman route that does not provide the required `podman` executable

## Notes
- This file is append-only discussion history.
- Do not add mutable tracking fields here (status, remaining work, open action items).
- Do not keep open-question backlogs here. If clarification is needed, ask in chat and append the resolved facts.
- If a fact becomes a binding implementation constraint, promote it to DECISIONS.yml.
- Keep each entry as short as the discussion allows.
- Evidence and detailed promotion metadata are optional; omit them when the entry stays clear without them.

Record boundary guidance:
- Keep one record focused on one cohesive decision theme. If an independent question, component, or follow-up appears, start a new discussion ID instead of extending unrelated history. Mention the prior record in Evidence / references when the new discussion continues from it.
- Use a practical reviewability signal: when the record reaches roughly 10 entries or 1,000 words, close it at a natural boundary and continue in a new discussion ID. This is a heuristic, not a hard parser-enforced limit; stay in the current record only when the next same-theme entry remains concise and reviewable.

Append rules:
- Append at EOF only; do not edit earlier sections.
- Do not add status tracking or remaining-work items.

## Entry List

### Entry 0001 (2026-12-24)
- Why now: A normal install selected mise for Podman, reported successful setup, then failed `podman --version` with command-not-found. A later interactive terminal command resolved the system Podman (`podman version 5.7.0`).
- Findings / trade-offs:
  - The helper's mise route checks `mise registry podman`, then installs and activates the tool, and finally verifies the required `podman` command. The existing test and decision treat registry presence as sufficient route capability.
  - Read-only inspection of the affected local mise install found `~/.local/share/mise/installs/podman/6.2.1/podman-remote` but no `podman` executable. `mise which podman` fails. Thus the package identifier exists but does not satisfy this helper's command contract; mise's generated shim can also take precedence over a system `podman` in an activated shell.
  - The installer correctly reports command verification failure rather than a successful install. The defect is the route being offered and selected based on an identifier-only probe, not the final verification check.
  - Existing system, Nix, proto, asdf, and Homebrew routes are separate concerns. This discussion is limited to the observed Podman/mise mismatch and does not authorize rewriting the user's global mise config or uninstalling its package.
- Focus areas:
  - Exclude mise as a Podman route unless its integration provides the required `podman` executable, and keep the existing command verification behavior.
  - Update the Podman mapping decision and focused tests so registry presence alone cannot offer a route known to provide only `podman-remote`.
- Explicit exclusions: Do not alias or symlink `podman-remote` to `podman`; do not change unrelated tool routes, Podman runtime setup, global routing policy, or the user's `~/.config/mise` state.
- Current conclusion: The Podman mise route is a false positive because the installed command does not match the required executable. The minimal candidate direction is to remove this route from Podman until it can provide `podman` itself; the helper must continue to reject any installation that fails `podman --version`.
- Promotion to DECISIONS.yml: pending discussion-validation; expected target is `installer-011-2-5-podman-installation-mapping`, with its status and link updated for this record.
- Next validation target: Confirm that excluding only Podman's mise route matches the original request and active route/verification contracts, preserves other Podman routes and tool mappings, and does not imply cleanup of user-owned mise configuration.
- Evidence / references: `DECISIONS.yml`; `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `records/dev-tools-020-podman-global-installation.md`; `mise registry podman`; `mise ls --installed podman`; `mise bin-paths podman@latest`; `mise which podman` (no executable); user-provided install output and `podman --version` result.

## Append Template (Copy and Append at EOF)

### Entry {next-sequence} ({timestamp})
- Why now:
- Findings / trade-offs:
- Current conclusion:
- Promotion to DECISIONS.yml:
- Evidence / references (optional):

### Entry 0002 (2026-12-24)
- Why now: Validate the proposed Podman/mise route correction against the original global-install request and active installer contracts before promotion.
- Findings / trade-offs:
  - The bounded scan covered the owning route probe, install/post-install/command-verification order, route and planned-command tests, Podman's existing mapping decision, and the previous Podman installation record.
  - Excluding only mise for Podman prevents selecting a package that lacks the required `podman` command. It preserves the helper's final verification as a guard and leaves other Podman routes and all other tools unchanged.
  - The system Podman observed after the failed helper run does not prove that the mise package provided the required command. Do not mask the mismatch by aliasing `podman-remote`; do not edit or remove the user's mise config as part of this repository change.
- Landscape and focus validation: PASS. The focused test surface explicitly asserts route capability, route list, planned command, and executable verification. The issue is localized to Podman's mise mapping rather than generic activation or Podman Compose behavior.
- Directional fit: PASS. The change ensures every offered Podman route can meet the existing `podman --version` contract without broadening the user's request.
- Contract fit: PASS. Keep explicit verified system/Nix/Homebrew mappings and existing capability-checked proto/asdf behavior; preserve global route filtering, exact command verification, and failure reporting. Do not create a symlink, run Podman setup, or modify user configuration.
- Hidden bindings and ownership: The Podman mapping sub-decision must explicitly state that mise is not a supported route while its registry package does not provide the required `podman` executable. Keep evidence and rationale here; user-facing docs need no change because this is route-selection behavior.
- Current conclusion: PASS. Promote one targeted exception under `installer-011-2-5-podman-installation-mapping`, then test that mise is not offered or planned for Podman.
- Promotion to DECISIONS.yml: ready -> `installer-011-2-5-podman-installation-mapping`.
- Evidence / references: `DECISIONS.yml`; `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `records/dev-tools-020-podman-global-installation.md`; local read-only inspection of mise's `podman-remote` installation and failed `mise which podman`.

### Entry 0003 (2026-12-24)
- Why now: Record the implementation and deterministic checks for the validated Podman/mise route correction.
- Findings / trade-offs:
  - `mise_tool_candidates` now excludes Podman; the route is not offered based on registry presence alone. The helper's existing `podman --version` verification remains unchanged.
  - The Podman route test keeps a successful mise registry mock and verifies that Podman is still mapped for Nix, proto, asdf, Homebrew, and system routes while mise is excluded.
  - No user mise configuration, installed package, or shell profile was changed by this repository update.
- Current conclusion: The mismatch is prevented for future helper installs without treating `podman-remote` as `podman` or weakening verification.
- Promotion to DECISIONS.yml: `installer-011-2-5-podman-installation-mapping` is ready for `✅️Implementation Approved`.
- Evidence / references: `bash tests/dev-tools.test.sh` (24 passed); `bash tests/install.test.sh` (18 passed); `bash -n templates/dev-tools.sh tests/dev-tools.test.sh tests/install.test.sh`; `templates/bin/shellcheck --severity=error templates/dev-tools.sh tests/dev-tools.test.sh tests/install.test.sh`; YAML parse; `git diff --check`.

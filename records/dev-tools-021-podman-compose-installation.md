# Decision Record: dev-tools-021-podman-compose-installation

## Metadata
- Created At: 2026-12-24
- Scope: Add podman-compose as an installable provider for Podman Compose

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
- Why now: The user chose `podman-compose` and asked for it to be added so Podman Compose works.
- Broad-scan findings:
  - The active `installer-011-optional-tool-installation` contract and helper already support Podman itself, global route filtering, version verification, dry-run, and AGENTS.md synchronization, but do not include a Compose provider.
  - Podman's official `podman compose` documentation describes it as a thin wrapper around an external provider. The default providers are `docker-compose` and `podman-compose`; `docker-compose` has precedence when both are installed. `PODMAN_COMPOSE_PROVIDER` or `containers.conf` can select a provider.
  - The upstream `podman-compose` project says it invokes Podman directly without a daemon and lists package installs for Debian (`apt`), Fedora (`dnf`), and Homebrew. It also documents Python, PyYAML, and python-dotenv dependencies; package managers should own these dependencies rather than a global pip install.
  - The helper uses explicit system/Homebrew package mappings, read-only Nix/proto/mise capability checks, installed asdf plugin checks, and global filtering to system/Nix/Homebrew/official/uv-tool. `podman-compose` needs its own command verification and package plan, while existing generic AGENTS.md synchronization can record the verified executable.
- Focus areas:
  - Add `podman-compose` as an independent optional tool adjacent to Podman, verified by its executable and `--version`.
  - Support global installation using existing system package managers with verified mappings (apt-get and dnf), Nix capability probing, and Homebrew's explicit formula mapping. Keep other local manager routes under their existing capability probes and build-mode contract.
  - Avoid global pip installation, implicit Podman installation, container runtime/socket setup, persistent provider selection, shell configuration, or changes to Podman's provider precedence. Document that Podman is a prerequisite and `docker-compose` takes precedence unless the provider is explicitly selected for a command.
- Candidate direction: Add `podman-compose` to the optional tool inventory and normal status/install/AGENTS.md flow. Use `podman-compose` as the executable and package/formula name; allow apt-get, dnf, Nix, Homebrew, and any other existing route only when its current capability contract confirms support. Add the no-build mode for any successful proto capability probe. Global route filtering should leave only system, Nix, and Homebrew. Do not write `containers.conf` or shell settings; users may set `PODMAN_COMPOSE_PROVIDER=podman-compose` for a command when Podman would otherwise choose an installed `docker-compose` first.
- Current conclusion: This adds the provider while respecting the existing optional-install workflow and avoiding hidden global Python/config changes. Validate that the explicit system mappings are limited to documented packages and that runtime selection behavior is clearly documented.
- Promotion to DECISIONS.yml: pending discussion-validation; expected targets are `installer-011-optional-tool-installation`, `installer-011-1-tool-order-and-prompt`, `installer-011-2-installation-backends` with a podman-compose mapping sub-decision, `installer-011-2-1-proto-prebuilt`, `installer-011-3-command-and-version-contract`, `installer-011-4-third-party-cli-scope`, `installer-011-14-global-install-scope`, and `installer-011-21-dry-run-preview`.
- Next validation target: Confirm the provider package mappings, global route constraints, no hidden dependency installation or persistent config changes, and documentation of Podman's provider precedence before promoting the exact contracts.
- Evidence / references: `DECISIONS.yml`; `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `README.md`; `records/dev-tools-020-podman-global-installation.md`; [Podman compose man page](https://docs.podman.io/en/latest/markdown/podman-compose.1.html); [podman-compose upstream README](https://github.com/containers/podman-compose).

## Append Template (Copy and Append at EOF)

### Entry {next-sequence} ({timestamp})
- Why now:
- Findings / trade-offs:
- Current conclusion:
- Promotion to DECISIONS.yml:
- Evidence / references (optional):

### Entry 0002 (2026-12-24)
- Why now: Validate the provider installation direction against Podman's documented provider selection and the active optional-tool contracts.
- Findings / trade-offs:
  - Landscape coverage is sufficient: the official Podman man page defines provider delegation and precedence; the provider's upstream README documents package installation, direct Podman execution, and runtime dependencies; the local helper/tests define installation scope, mapping, verification, and documentation surfaces.
  - The provider is not bundled by Podman and must be installed separately. Existing OS package, Nix, Homebrew, and capability-checked manager routes can integrate it without a new installer backend. Global scope can use system, Nix, and Homebrew only. Global pip installation would bypass current manager and Python environment safeguards.
  - Installing podman-compose does not change `podman compose` precedence: `docker-compose` remains first when installed. Persistently changing `containers.conf` or shell configuration would exceed the request and conflict with current global-install boundaries; a command-scoped `PODMAN_COMPOSE_PROVIDER=podman-compose` override is available and should be documented.
- Landscape and focus validation: PASS. Active optional-tool decisions, helper route mechanisms, tests, README, and upstream provider behavior are covered; focused implementation scope follows from the required provider binary and explicit package routes.
- Directional fit: PASS. Adding the standalone provider makes Compose available through both `podman-compose` and Podman's external-provider wrapper without silently selecting or configuring a different runtime.
- Contract fit: PASS. Retain Linux/WSL and optional selection, use existing version verification/dry-run/AGENTS.md recording, and preserve the `--global` route allowlist. Do not install Podman implicitly, use pip, enable a socket, alter persistent provider settings, or change Podman's default provider precedence. Document that Podman is required and how to select the provider for one command when `docker-compose` is also present.
- Hidden bindings and ownership: Promote tool order/name, manager mappings, verification, proto prebuilt behavior, runtime non-goals, global route allowlist, and preview behavior into `DECISIONS.yml`. Keep provider-selection explanation in README as user guidance, with decision rationale here.
- Current conclusion: PASS. The direction is specific enough to implement and maintains existing decision boundaries.
- Promotion to DECISIONS.yml: update `installer-011-optional-tool-installation`, `installer-011-1-tool-order-and-prompt`, `installer-011-2-installation-backends` with `installer-011-2-6-podman-compose-installation-mapping`, `installer-011-2-1-proto-prebuilt`, `installer-011-3-command-and-version-contract`, `installer-011-4-third-party-cli-scope`, `installer-011-14-global-install-scope`, and `installer-011-21-dry-run-preview`.
- Evidence / references: `DECISIONS.yml`; `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `README.md`; [Podman compose man page](https://docs.podman.io/en/latest/markdown/podman-compose.1.html); [podman-compose upstream README](https://github.com/containers/podman-compose).

### Entry 0003 (2026-12-24)
- Why now: Complete promotion of the validated Podman Compose provider contract before implementation.
- Findings / trade-offs: The active tool set now includes `podman-compose`; package mapping is explicit for apt-get/dnf and Homebrew, with existing Nix and manager capability probes retained. Global candidates are system, Nix, and Homebrew. Podman remains a prerequisite but is not installed implicitly; pip, socket setup, persistent provider selection, and configuration writes remain excluded.
- Current conclusion: Decision promotion is complete and implementation may begin within the recorded scope.
- Promotion to DECISIONS.yml: promoted -> `installer-011-optional-tool-installation`, `installer-011-1-tool-order-and-prompt`, `installer-011-2-installation-backends`, `installer-011-2-1-proto-prebuilt`, `installer-011-2-6-podman-compose-installation-mapping`, `installer-011-3-command-and-version-contract`, `installer-011-4-third-party-cli-scope`, `installer-011-8-install-method-selection`, `installer-011-14-global-install-scope`, `installer-011-21-dry-run-preview`.
- Evidence / references: `DECISIONS.yml`; `ruby -e 'require "yaml"; YAML.load_file("DECISIONS.yml", aliases: true)'`.

### Entry 0004 (2026-12-24)
- Why now: Record the Compose provider implementation and executable verification for the promoted decisions.
- Findings / trade-offs:
  - The helper now treats `podman-compose` as an independent optional tool, using explicit apt-get/dnf/Homebrew mappings and existing Nix/proto/mise/asdf capability probes. Global route filtering remains limited to system, Nix, and Homebrew. It is included in command verification and AGENTS.md synchronization.
  - README documents direct `podman-compose up` and the command-scoped `PODMAN_COMPOSE_PROVIDER=podman-compose podman compose up` override. It explains that `docker-compose` has default precedence when installed. No provider config, socket, shell state, Podman binary, or pip dependency is changed/installed implicitly.
  - Validation passed: 24 dev-tools tests, 18 installer integration tests, Bash syntax checks, ShellCheck at error severity, decision YAML parsing, and `git diff --check`. Warning-severity ShellCheck still reports existing warnings in the helper and test harness.
- Current conclusion: The implementation provides the requested Compose provider install while preserving Podman's external-provider behavior and existing global installation boundaries.
- Promotion to DECISIONS.yml: No additional constraints were discovered; finalize the promoted Compose decisions as implementation approved.
- Evidence / references: `DECISIONS.yml`; `README.md`; `templates/dev-tools.sh`; `tests/dev-tools.test.sh`; `tests/install.test.sh`; `bash tests/dev-tools.test.sh`; `bash tests/install.test.sh`; `bash -n templates/dev-tools.sh tests/dev-tools.test.sh`; `templates/bin/shellcheck --severity=error templates/dev-tools.sh tests/dev-tools.test.sh`; `ruby -e 'require "yaml"; YAML.load_file("DECISIONS.yml", aliases: true)'`; `git diff --check`; [Podman compose man page](https://docs.podman.io/en/latest/markdown/podman-compose.1.html); [podman-compose upstream README](https://github.com/containers/podman-compose).
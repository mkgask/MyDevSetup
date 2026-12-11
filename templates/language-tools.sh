#!/usr/bin/env bash

set -euo pipefail

SHELLCHECK_VERSION="0.11.0"
SHELLCHECK_RELEASE_BASE_URL="https://github.com/koalaman/shellcheck/releases/download"
AGENTS_PATH="${DEV_TOOLS_AGENTS_PATH:-AGENTS.md}"
MANAGED_BLOCK_BEGIN='<!-- BEGIN MYDEVSETUP DEV TOOLS -->'
MANAGED_BLOCK_END='<!-- END MYDEVSETUP DEV TOOLS -->'

print_usage() {
	cat <<'USAGE'
Usage:
	language-tools.sh <install|init> <tool> [tool ...]

Available tools:
	shell (ShellCheck): install
	ts (pnpm / TypeScript): install, init
USAGE
}

log_info() {
	printf '[INFO] %s\n' "$1"
}

log_success() {
	printf '[✅SUCCESS] %s\n' "$1"
}

log_warning() {
	printf '[⚠️WARNING] %s\n' "$1"
}

log_error() {
	printf '[❌️ERROR] %s\n' "$1" >&2
}

local_shellcheck_command_path() {
	local helper_directory="$1"
	local project_directory=""
	local project_prefix=""
	local helper_relative_path=""

	if ! project_directory="$(pwd -P)"; then
		log_error "Could not resolve the project directory for ShellCheck guidance"
		return 1
	fi

	if [[ "$helper_directory" == "$project_directory" ]]; then
		printf '%s' "bin/shellcheck"
		return 0
	fi

	project_prefix="${project_directory%/}/"
	case "$helper_directory" in
		"$project_prefix"*)
			helper_relative_path="${helper_directory#"$project_prefix"}"
			printf '%s/bin/shellcheck' "$helper_relative_path"
			;;
		*)
			printf '%s/bin/shellcheck' "$helper_directory"
			;;
	esac
}

cleanup_gitignore_temporary_file() {
	local temporary_file="$1"

	if [[ -n "$temporary_file" ]] && [[ -e "$temporary_file" ]]; then
		if ! rm -f -- "$temporary_file"; then
			log_error "Could not remove temporary .gitignore file: $temporary_file"
		fi
	fi
}

update_shellcheck_gitignore() {
	local helper_directory="$1"
	local shellcheck_path="$2"
	local ignore_entry="bin/"
	local gitignore_path="$helper_directory/.gitignore"
	local temporary_file=""
	local required_command=""
	local current_umask=""
	local new_file_mode=""
	local last_character=""
	local grep_status=0

	if [[ "$shellcheck_path" == /* ]]; then
		log_info "ShellCheck helper is outside the project root; helper .gitignore was not changed"
		return 0
	fi

	if [[ "$shellcheck_path" != */shellcheck ]]; then
		log_error "Could not derive the helper-local ShellCheck binary directory for .gitignore"
		return 1
	fi

	for required_command in chmod cp grep mv mktemp rm tail; do
		if ! command -v "$required_command" >/dev/null 2>&1; then
			log_error "Required command is unavailable for helper .gitignore update: $required_command"
			return 1
		fi
	done

	if [[ -L "$gitignore_path" ]]; then
		log_error "Cannot safely update helper .gitignore: $gitignore_path"
		return 1
	fi

	if [[ -e "$gitignore_path" ]] && [[ ! -f "$gitignore_path" || ! -r "$gitignore_path" ]]; then
		log_error "Cannot safely update helper .gitignore: $gitignore_path"
		return 1
	fi

	if [[ -e "$gitignore_path" && ! -w "$gitignore_path" ]]; then
		log_error "Cannot safely update helper .gitignore: $gitignore_path"
		return 1
	fi

	if [[ -f "$gitignore_path" ]]; then
		if grep -Fqx -- "$ignore_entry" "$gitignore_path"; then
			log_info "ShellCheck binary directory is already ignored in helper .gitignore: $gitignore_path"
			return 0
		else
			grep_status="$?"
		fi

		if [[ "$grep_status" -ne 1 ]]; then
			log_error "Could not inspect helper .gitignore: $gitignore_path"
			return 1
		fi
	fi

	if ! temporary_file="$(mktemp "$helper_directory/.gitignore.XXXXXX")"; then
		log_error "Could not create a temporary helper .gitignore file in $helper_directory"
		return 1
	fi

	if [[ -f "$gitignore_path" ]]; then
		if ! cp -p "$gitignore_path" "$temporary_file"; then
			log_error "Could not preserve helper .gitignore permissions: $gitignore_path"
			cleanup_gitignore_temporary_file "$temporary_file"
			return 1
		fi

		if ! last_character="$(tail -c 1 "$gitignore_path")"; then
			log_error "Could not inspect the end of helper .gitignore: $gitignore_path"
			cleanup_gitignore_temporary_file "$temporary_file"
			return 1
		fi
		if [[ -n "$last_character" ]] && ! printf '\n' >> "$temporary_file"; then
			log_error "Could not prepare helper .gitignore for the new entry: $gitignore_path"
			cleanup_gitignore_temporary_file "$temporary_file"
			return 1
		fi
	else
		current_umask="$(umask)"
		new_file_mode="$(printf '%o' "$((0666 & ~(8#$current_umask)))")"
		if ! chmod "$new_file_mode" "$temporary_file"; then
			log_error "Could not set permissions for new helper .gitignore"
			cleanup_gitignore_temporary_file "$temporary_file"
			return 1
		fi
	fi

	if ! printf '%s\n' "$ignore_entry" >> "$temporary_file"; then
		log_error "Could not append the ShellCheck entry to helper .gitignore"
		cleanup_gitignore_temporary_file "$temporary_file"
		return 1
	fi

	if ! mv -f "$temporary_file" "$gitignore_path"; then
		log_error "Could not replace helper .gitignore: $gitignore_path"
		cleanup_gitignore_temporary_file "$temporary_file"
		return 1
	fi

	log_success "Added bin/ to helper .gitignore: $gitignore_path"
}

cleanup_agents_temporary_file() {
	local temporary_file="$1"

	if [[ -n "$temporary_file" ]] && [[ -e "$temporary_file" ]]; then
		if ! rm -f -- "$temporary_file"; then
			log_error "Could not remove temporary AGENTS.md file: $temporary_file"
		fi
	fi
}

update_agents_shellcheck_guidance() {
	local shellcheck_path="$1"
	local shellcheck_command=""
	local awk_shellcheck_entry=""
	local entry=""
	local agents_directory=""
	local temporary_file=""
	local begin_count=0
	local end_count=0
	local required_command=""
	local current_umask=""
	local new_file_mode=""

	for required_command in awk chmod cp dirname grep mkdir mktemp mv rm; do
		if ! command -v "$required_command" >/dev/null 2>&1; then
			log_error "Required command is unavailable for ShellCheck AGENTS.md update: $required_command"
			return 1
		fi
	done

	if [[ -L "$AGENTS_PATH" ]]; then
		log_error "Cannot safely update AGENTS.md: $AGENTS_PATH"
		return 1
	fi

	if [[ -e "$AGENTS_PATH" ]] && [[ ! -f "$AGENTS_PATH" || ! -r "$AGENTS_PATH" ]]; then
		log_error "Cannot safely update AGENTS.md: $AGENTS_PATH"
		return 1
	fi

	if [[ -e "$AGENTS_PATH" && ! -w "$AGENTS_PATH" ]]; then
		log_error "Cannot safely update AGENTS.md: $AGENTS_PATH"
		return 1
	fi

	printf -v shellcheck_command '%q' "$shellcheck_path"
	entry="- \`ShellCheck\`: \`$shellcheck_command\` - Use it to lint shell scripts when relevant."
	awk_shellcheck_entry="${entry//\\/\\\\}"
	awk_shellcheck_entry="${awk_shellcheck_entry//\"/\\\"}"

	if [[ -f "$AGENTS_PATH" ]]; then
		begin_count="$(grep -Fxc "$MANAGED_BLOCK_BEGIN" "$AGENTS_PATH" || true)"
		end_count="$(grep -Fxc "$MANAGED_BLOCK_END" "$AGENTS_PATH" || true)"
	fi

	if [[ "$begin_count" -gt 1 || "$end_count" -gt 1 || "$begin_count" -ne "$end_count" ]]; then
		log_error "Cannot update incomplete AGENTS.md managed block"
		return 1
	fi

	if [[ "$begin_count" -eq 1 ]] && ! awk \
		-v begin_marker="$MANAGED_BLOCK_BEGIN" \
		-v end_marker="$MANAGED_BLOCK_END" '
			$0 == begin_marker {
				if (seen_begin || seen_end) invalid = 1
				seen_begin = 1
			}
			$0 == end_marker {
				if (!seen_begin || seen_end) invalid = 1
				seen_end = 1
			}
			END {
				if (invalid || !seen_begin || !seen_end) exit 1
			}
		' "$AGENTS_PATH"; then
		log_error "Cannot update incomplete AGENTS.md managed block"
		return 1
	fi

	agents_directory="$(dirname "$AGENTS_PATH")"
	if [[ ! -d "$agents_directory" ]] && ! mkdir -p "$agents_directory"; then
		log_error "Could not create AGENTS.md directory: $agents_directory"
		return 1
	fi

	if ! temporary_file="$(mktemp "$agents_directory/.language-tools.XXXXXX")"; then
		log_error "Could not create a temporary AGENTS.md file in $agents_directory"
		return 1
	fi

	if [[ -f "$AGENTS_PATH" ]]; then
		if ! cp -p "$AGENTS_PATH" "$temporary_file"; then
			log_error "Could not preserve AGENTS.md permissions: $AGENTS_PATH"
			cleanup_agents_temporary_file "$temporary_file"
			return 1
		fi
	else
		current_umask="$(umask)"
		new_file_mode="$(printf '%o' "$((0666 & ~(8#$current_umask)))")"
		if ! chmod "$new_file_mode" "$temporary_file"; then
			log_error "Could not set permissions for new AGENTS.md"
			cleanup_agents_temporary_file "$temporary_file"
			return 1
		fi
	fi

	if [[ "$begin_count" -eq 1 ]]; then
		if ! awk \
			-v begin_marker="$MANAGED_BLOCK_BEGIN" \
			-v end_marker="$MANAGED_BLOCK_END" \
			-v shellcheck_entry="$awk_shellcheck_entry" '
				$0 == begin_marker {
					inside_block = 1
					print
					next
				}
				$0 == end_marker {
					if (inside_block && !entry_written) print shellcheck_entry
					inside_block = 0
					print
					next
				}
				inside_block && $0 ~ /^- `ShellCheck`:/ {
					if (!entry_written) print shellcheck_entry
					entry_written = 1
					next
				}
				{ print }
			' "$AGENTS_PATH" > "$temporary_file"; then
			log_error "Could not update the ShellCheck entry in AGENTS.md: $AGENTS_PATH"
			cleanup_agents_temporary_file "$temporary_file"
			return 1
		fi
	else
		if [[ -f "$AGENTS_PATH" ]]; then
			if ! awk \
				-v begin_marker="$MANAGED_BLOCK_BEGIN" \
				-v end_marker="$MANAGED_BLOCK_END" \
				-v shellcheck_entry="$awk_shellcheck_entry" '
					{ print; last_line = $0 }
					END {
						if (NR > 0 && last_line != "") print ""
						print begin_marker
						print "## Installed development tools"
						print shellcheck_entry
						print end_marker
					}
				' "$AGENTS_PATH" > "$temporary_file"; then
				log_error "Could not append ShellCheck guidance to AGENTS.md: $AGENTS_PATH"
				cleanup_agents_temporary_file "$temporary_file"
				return 1
			fi
		elif ! printf '%s\n' \
			"$MANAGED_BLOCK_BEGIN" \
			'## Installed development tools' \
			"$entry" \
			"$MANAGED_BLOCK_END" > "$temporary_file"; then
			log_error "Could not append ShellCheck guidance to AGENTS.md: $AGENTS_PATH"
			cleanup_agents_temporary_file "$temporary_file"
			return 1
		fi
	fi

	if ! mv -f "$temporary_file" "$AGENTS_PATH"; then
		log_error "Could not replace AGENTS.md: $AGENTS_PATH"
		cleanup_agents_temporary_file "$temporary_file"
		return 1
	fi

	log_success "Updated ShellCheck guidance in AGENTS.md: $AGENTS_PATH"
}

release_asset_for_platform() {
	local operating_system="$1"
	local architecture="$2"

	case "$operating_system:$architecture" in
		Linux:x86_64|Linux:amd64)
			printf '%s' "linux.x86_64"
			;;
		Linux:aarch64|Linux:arm64)
			printf '%s' "linux.aarch64"
			;;
		Linux:armv6l|Linux:armv6hf)
			printf '%s' "linux.armv6hf"
			;;
		Linux:riscv64)
			printf '%s' "linux.riscv64"
			;;
		Darwin:x86_64|Darwin:amd64)
			printf '%s' "darwin.x86_64"
			;;
		Darwin:arm64|Darwin:aarch64)
			printf '%s' "darwin.aarch64"
			;;
		*)
			return 1
			;;
	esac
}

find_global_package_manager() {
	local operating_system="$1"
	local manager_name=""
	local -a manager_candidates=()

	case "$operating_system" in
		Darwin)
			manager_candidates=(brew nix)
			;;
		Linux)
			manager_candidates=(apt-get dnf yum pacman zypper apk nix brew)
			;;
		*)
			manager_candidates=(nix brew apt-get dnf yum pacman zypper apk)
			;;
	esac

	for manager_name in "${manager_candidates[@]}"; do
		if command -v "$manager_name" >/dev/null 2>&1; then
			printf '%s' "$manager_name"
			return 0
		fi
	done

	return 1
}

run_as_root() {
	if ((EUID == 0)); then
		"$@"
		return $?
	fi

	if ! command -v sudo >/dev/null 2>&1; then
		log_error "Root privileges are required for global ShellCheck installation; install sudo or run as root"
		return 1
	fi

	sudo "$@"
}

install_shellcheck_globally() {
	local operating_system="$1"
	local manager_name=""

	if ! manager_name="$(find_global_package_manager "$operating_system")"; then
		log_error "No supported global package manager is available for the ShellCheck fallback"
		return 1
	fi

	log_info "Installing ShellCheck globally via $manager_name"

	case "$manager_name" in
		apt-get)
			if ! run_as_root apt-get install -y shellcheck; then
				log_error "Global ShellCheck installation failed via apt-get"
				return 1
			fi
			;;
		dnf)
			if ! run_as_root dnf install -y ShellCheck; then
				log_error "Global ShellCheck installation failed via dnf"
				return 1
			fi
			;;
		yum)
			if ! run_as_root yum install -y ShellCheck; then
				log_error "Global ShellCheck installation failed via yum"
				return 1
			fi
			;;
		pacman)
			if ! run_as_root pacman -S --noconfirm shellcheck; then
				log_error "Global ShellCheck installation failed via pacman"
				return 1
			fi
			;;
		zypper)
			if ! run_as_root zypper --non-interactive install --no-recommends ShellCheck; then
				log_error "Global ShellCheck installation failed via zypper"
				return 1
			fi
			;;
		apk)
			if ! run_as_root apk add --no-cache shellcheck; then
				log_error "Global ShellCheck installation failed via apk"
				return 1
			fi
			;;
		nix)
			if ! nix profile install nixpkgs#shellcheck; then
				log_error "Global ShellCheck installation failed via nix"
				return 1
			fi
			;;
		brew)
			if ! brew install shellcheck; then
				log_error "Global ShellCheck installation failed via brew"
				return 1
			fi
			;;
	esac

	log_success "ShellCheck installation command completed via $manager_name"
}

is_matching_local_shellcheck() {
	local shellcheck_path="$1"
	local version_output=""

	[[ -x "$shellcheck_path" ]] || return 1
	if ! version_output="$("$shellcheck_path" --version 2>&1)"; then
		return 1
	fi

	[[ "$version_output" == *"version $SHELLCHECK_VERSION"* ]]
}

cleanup_local_installation() {
	local temporary_directory="$1"
	local temporary_install_path="$2"

	if [[ -n "$temporary_install_path" ]] && [[ -e "$temporary_install_path" ]]; then
		if ! rm -f -- "$temporary_install_path"; then
			log_error "Could not remove temporary file: $temporary_install_path"
		fi
	fi

	if [[ -n "$temporary_directory" ]] && [[ -d "$temporary_directory" ]]; then
		if ! rm -rf -- "$temporary_directory"; then
			log_error "Could not remove temporary directory: $temporary_directory"
		fi
	fi
}

install_shellcheck_locally() {
	local helper_directory="$1"
	local release_asset="$2"
	local install_directory="$helper_directory/bin"
	local install_path="$install_directory/shellcheck"
	local archive_name="shellcheck-v${SHELLCHECK_VERSION}.${release_asset}.tar.gz"
	local archive_binary="shellcheck-v${SHELLCHECK_VERSION}/shellcheck"
	local download_url="$SHELLCHECK_RELEASE_BASE_URL/v${SHELLCHECK_VERSION}/$archive_name"
	local temporary_directory=""
	local temporary_install_path=""
	local required_command=""

	if is_matching_local_shellcheck "$install_path"; then
		log_info "ShellCheck v$SHELLCHECK_VERSION is already installed at $install_path"
		return 0
	fi

	for required_command in curl tar mktemp mkdir cp chmod mv rm; do
		if ! command -v "$required_command" >/dev/null 2>&1; then
			log_error "Required command is unavailable for local ShellCheck installation: $required_command"
			return 1
		fi
	done

	if ! mkdir -p "$install_directory"; then
		log_error "Could not create project-local tool directory: $install_directory"
		return 1
	fi

	if ! temporary_directory="$(mktemp -d)"; then
		log_error "Could not create a temporary directory for ShellCheck installation"
		return 1
	fi

	if ! curl --proto '=https' --tlsv1.2 -fsSL "$download_url" -o "$temporary_directory/$archive_name"; then
		log_error "Failed to download ShellCheck v$SHELLCHECK_VERSION from the official release"
		cleanup_local_installation "$temporary_directory" "$temporary_install_path"
		return 1
	fi

	if ! tar -xzf "$temporary_directory/$archive_name" -C "$temporary_directory" "$archive_binary"; then
		log_error "Failed to extract ShellCheck v$SHELLCHECK_VERSION from the official release"
		cleanup_local_installation "$temporary_directory" "$temporary_install_path"
		return 1
	fi

	if [[ ! -f "$temporary_directory/$archive_binary" ]]; then
		log_error "The ShellCheck release archive did not contain the expected binary"
		cleanup_local_installation "$temporary_directory" "$temporary_install_path"
		return 1
	fi

	if ! temporary_install_path="$(mktemp "$install_directory/.shellcheck.XXXXXX")"; then
		log_error "Could not create a temporary install file in $install_directory"
		cleanup_local_installation "$temporary_directory" "$temporary_install_path"
		return 1
	fi

	if ! cp "$temporary_directory/$archive_binary" "$temporary_install_path"; then
		log_error "Could not copy the ShellCheck binary into $install_directory"
		cleanup_local_installation "$temporary_directory" "$temporary_install_path"
		return 1
	fi

	if ! chmod 0755 "$temporary_install_path"; then
		log_error "Could not make the project-local ShellCheck binary executable"
		cleanup_local_installation "$temporary_directory" "$temporary_install_path"
		return 1
	fi

	if ! mv -f "$temporary_install_path" "$install_path"; then
		log_error "Could not install the project-local ShellCheck binary at $install_path"
		cleanup_local_installation "$temporary_directory" "$temporary_install_path"
		return 1
	fi

	if [[ -e "$temporary_install_path" ]]; then
		cleanup_local_installation "" "$temporary_install_path"
	fi
	if [[ -d "$temporary_directory" ]] && ! rm -rf -- "$temporary_directory"; then
		log_error "ShellCheck was installed, but temporary files could not be removed"
		return 1
	fi

	log_success "Installed ShellCheck v$SHELLCHECK_VERSION at $install_path"
}

install_shellcheck() {
	local helper_directory="$1"
	local operating_system="$2"
	local architecture="$3"
	local release_asset=""
	local shellcheck_path=""

	if release_asset="$(release_asset_for_platform "$operating_system" "$architecture")"; then
		if ! install_shellcheck_locally "$helper_directory" "$release_asset"; then
			return 1
		fi
		if ! shellcheck_path="$(local_shellcheck_command_path "$helper_directory")"; then
			return 1
		fi
		if ! update_shellcheck_gitignore "$helper_directory" "$shellcheck_path"; then
			return 1
		fi
	else
		if ! install_shellcheck_globally "$operating_system"; then
			return 1
		fi
		shellcheck_path="shellcheck"
	fi

	update_agents_shellcheck_guidance "$shellcheck_path"
}

install_pnpm() {
	local pnpm_version=""

	if command -v pnpm >/dev/null 2>&1; then
		if ! pnpm_version="$(pnpm --version 2>&1)"; then
			log_error "The existing pnpm command is unavailable or not working: $pnpm_version"
			return 1
		fi
		log_info "pnpm $pnpm_version is already available"
		return 0
	fi

	if ! command -v npm >/dev/null 2>&1; then
		log_error "npm is required to install pnpm; install Node.js and npm first"
		return 1
	fi

	log_info "Installing pnpm globally through npm"
	if ! npm install --global pnpm; then
		log_error "pnpm installation via npm failed"
		return 1
	fi

	if ! command -v pnpm >/dev/null 2>&1; then
		log_error "pnpm installation completed, but pnpm is not available in PATH"
		return 1
	fi
	if ! pnpm_version="$(pnpm --version 2>&1)"; then
		log_error "pnpm installation completed, but the pnpm command is not working: $pnpm_version"
		return 1
	fi

	log_success "Installed pnpm $pnpm_version globally"
}

read_package_metadata() {
	local metadata_key="$1"

	node -e '
		const fs = require("fs");
		const manifest = JSON.parse(fs.readFileSync("package.json", "utf8"));

		switch (process.argv[1]) {
			case "package-manager":
				if (manifest.packageManager === undefined) {
					process.stdout.write("");
				} else if (typeof manifest.packageManager === "string") {
					process.stdout.write(manifest.packageManager);
				} else {
					process.exit(2);
				}
				break;
			case "typescript-declared": {
				const sections = ["dependencies", "devDependencies"];
				const isDeclared = sections.some((section) => {
					const dependencies = manifest[section];
					return dependencies && Object.prototype.hasOwnProperty.call(dependencies, "typescript");
				});
				process.stdout.write(isDeclared ? "yes" : "no");
				break;
			}
			default:
				process.exit(2);
		}
	' "$metadata_key"
}

validate_typescript_project_paths() {
	local project_path=""

	for project_path in package.json tsconfig.json; do
		if [[ -L "$project_path" ]]; then
			log_error "Cannot safely initialize TypeScript project through a symlink: $project_path"
			return 1
		fi
		if [[ -e "$project_path" && ! -f "$project_path" ]]; then
			log_error "Cannot safely initialize TypeScript project because the path is not a regular file: $project_path"
			return 1
		fi
	done
}

validate_typescript_package_manager() {
	local package_manager=""
	local lockfile=""
	local -a foreign_lockfiles=(
		package-lock.json
		npm-shrinkwrap.json
		yarn.lock
		bun.lock
		bun.lockb
	)

	for lockfile in "${foreign_lockfiles[@]}"; do
		if [[ -e "$lockfile" || -L "$lockfile" ]]; then
			log_error "The project contains a lockfile for another package manager: $lockfile"
			return 1
		fi
	done

	if [[ ! -e package.json ]]; then
		return 0
	fi
	if ! package_manager="$(read_package_metadata package-manager 2>&1)"; then
		log_error "Could not inspect packageManager in package.json: $package_manager"
		return 1
	fi

	case "$package_manager" in
		""|pnpm|pnpm@*)
			;;
		*)
			log_error "The project uses another package manager ($package_manager); refusing to initialize with pnpm"
			return 1
			;;
	esac
}

ensure_typescript_dependency() {
	local dependency_status=""
	local -a pnpm_add_arguments=(add --save-dev)

	if ! dependency_status="$(read_package_metadata typescript-declared 2>&1)"; then
		log_error "Could not inspect TypeScript dependencies in package.json: $dependency_status"
		return 1
	fi

	case "$dependency_status" in
		yes)
			;;
		no)
			if [[ -f pnpm-workspace.yaml ]]; then
				pnpm_add_arguments+=(--workspace-root)
			fi
			pnpm_add_arguments+=(typescript)
			if ! pnpm "${pnpm_add_arguments[@]}"; then
				log_error "Could not add TypeScript as a project dev dependency"
				return 1
			fi
			;;
		*)
			log_error "Could not determine whether TypeScript is declared in package.json"
			return 1
			;;
	esac

	if [[ ! -x node_modules/.bin/tsc ]]; then
		if ! pnpm install --prod=false; then
			log_error "Could not install project dependencies with pnpm"
			return 1
		fi
	fi

	if [[ ! -x node_modules/.bin/tsc ]]; then
		log_error "The project TypeScript compiler is not available after pnpm setup"
		return 1
	fi
}

init_typescript() {
	local pnpm_version=""

	if ! command -v pnpm >/dev/null 2>&1; then
		log_error "pnpm is required; run install ts first"
		return 1
	fi
	if ! pnpm_version="$(pnpm --version 2>&1)"; then
		log_error "The existing pnpm command is unavailable or not working: $pnpm_version"
		return 1
	fi
	if ! command -v node >/dev/null 2>&1; then
		log_error "Node.js is required for TypeScript project initialization"
		return 1
	fi
	if ! command -v npx >/dev/null 2>&1; then
		log_error "npx is required for TypeScript project initialization"
		return 1
	fi

	if ! validate_typescript_project_paths; then
		return 1
	fi
	if ! validate_typescript_package_manager; then
		return 1
	fi

	if [[ ! -e package.json ]]; then
		if ! pnpm init; then
			log_error "pnpm init failed"
			return 1
		fi
		if [[ ! -f package.json || -L package.json ]]; then
			log_error "pnpm init completed without creating a regular package.json"
			return 1
		fi
	fi

	if ! validate_typescript_package_manager; then
		return 1
	fi
	if ! ensure_typescript_dependency; then
		return 1
	fi

	if [[ ! -e tsconfig.json ]]; then
		if ! npx tsc --init; then
			log_error "npx tsc --init failed"
			return 1
		fi
		if [[ ! -f tsconfig.json || -L tsconfig.json ]]; then
			log_error "npx tsc --init completed without creating a regular tsconfig.json"
			return 1
		fi
	fi

	log_success "Initialized the TypeScript project with pnpm $pnpm_version"
}

main() {
	local mode=""
	local requested_tool=""
	local helper_directory="${BASH_SOURCE[0]%/*}"
	local operating_system=""
	local architecture=""
	local has_shell_tool=0

	if (($# == 0)); then
		print_usage
		return 0
	fi

	mode="$1"
	shift

	case "$mode" in
		install|init)
			;;
		*)
			print_usage
			log_error "Unsupported mode: $mode"
			return 1
			;;
	esac

	if (($# == 0)); then
		print_usage
		log_error "The $mode mode requires at least one tool"
		return 1
	fi

	for requested_tool in "$@"; do
		case "$mode:$requested_tool" in
			install:shell|install:ts|init:ts)
				;;
			*)
				print_usage
				log_error "Unsupported tool for $mode mode: $requested_tool"
				return 1
				;;
		esac

		if [[ "$requested_tool" == "shell" ]]; then
			has_shell_tool=1
		fi
	done

	if [[ "$mode" == "install" && "$has_shell_tool" -eq 1 ]]; then
		if [[ "$helper_directory" == "${BASH_SOURCE[0]}" ]]; then
			helper_directory="."
		fi
		if ! helper_directory="$(cd -- "$helper_directory" && pwd -P)"; then
			log_error "Could not resolve the language-tools helper directory"
			return 1
		fi

		if ! operating_system="$(uname -s)" || ! architecture="$(uname -m)"; then
			log_error "Could not determine the operating system and architecture for ShellCheck"
			return 1
		fi
	fi

	for requested_tool in "$@"; do
		case "$mode:$requested_tool" in
			install:shell)
				if ! install_shellcheck "$helper_directory" "$operating_system" "$architecture"; then
					return 1
				fi
				;;
			install:ts)
				if ! install_pnpm; then
					return 1
				fi
				;;
			init:ts)
				if ! init_typescript; then
					return 1
				fi
				;;
		esac
	done
}

if [[ "${BASH_SOURCE[0]:-$0}" == "$0" ]]; then
	main "$@"
fi

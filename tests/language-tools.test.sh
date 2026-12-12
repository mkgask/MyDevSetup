#!/usr/bin/env bash

set -euo pipefail

TESTS_DIRECTORY="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIRECTORY="$(cd -- "$TESTS_DIRECTORY/.." && pwd)"
HELPER_TEMPLATE_PATH="$PROJECT_DIRECTORY/templates/language-tools.sh"
SYSTEM_NODE_COMMAND="$(command -v node || true)"
TEST_ROOT="$(mktemp -d)"
PASS_COUNT=0

cleanup() {
	rm -rf "$TEST_ROOT"
}

trap cleanup EXIT

fail_test() {
	printf '[FAIL] %s\n' "$1" >&2
	return 1
}

assert_equal() {
	local expected="$1"
	local actual="$2"
	local description="$3"

	if [[ "$expected" != "$actual" ]]; then
		printf '[FAIL] %s\nexpected:\n%s\nactual:\n%s\n' "$description" "$expected" "$actual" >&2
		return 1
	fi
}

assert_contains() {
	local expected="$1"
	local file_path="$2"
	local description="$3"

	if ! grep -Fq -- "$expected" "$file_path"; then
		printf '[FAIL] %s\nmissing: %s\n' "$description" "$expected" >&2
		return 1
	fi
}

assert_not_contains() {
	local unexpected="$1"
	local file_path="$2"
	local description="$3"

	if grep -Fq -- "$unexpected" "$file_path"; then
		printf '[FAIL] %s\nunexpected: %s\n' "$description" "$unexpected" >&2
		return 1
	fi
}

assert_valid_json() {
	local file_path="$1"
	local description="$2"

	if ! "$SYSTEM_NODE_COMMAND" -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));' "$file_path"; then
		printf '[FAIL] %s\ninvalid JSON: %s\n' "$description" "$file_path" >&2
		return 1
	fi
}

write_mock_command() {
	local command_path="$1"
	shift

	printf '%s\n' '#!/usr/bin/env bash' "$@" > "$command_path"
	chmod +x "$command_path"
}

prepare_fixture() {
	local fixture_name="$1"

	FIXTURE_ROOT="$TEST_ROOT/$fixture_name"
	PROJECT_ROOT="$FIXTURE_ROOT/project"
	HELPER_DIRECTORY="$PROJECT_ROOT/.dev"
	PROJECT_AGENTS_PATH="$PROJECT_ROOT/AGENTS.md"
	MOCK_BIN="$FIXTURE_ROOT/bin"
	MOCK_LOG="$FIXTURE_ROOT/commands.log"
	OUTPUT_LOG="$FIXTURE_ROOT/output.log"

	mkdir -p "$HELPER_DIRECTORY" "$MOCK_BIN"
	cp "$HELPER_TEMPLATE_PATH" "$HELPER_DIRECTORY/language-tools.sh"
	printf '%s\n' '# Project guidance' > "$PROJECT_AGENTS_PATH"
	: > "$MOCK_LOG"
	: > "$OUTPUT_LOG"

	export FIXTURE_ROOT PROJECT_ROOT HELPER_DIRECTORY PROJECT_AGENTS_PATH MOCK_BIN MOCK_LOG OUTPUT_LOG
}

install_command_mocks() {
	local operating_system="$1"
	local architecture="$2"
	local curl_status="${3:-0}"
	local tar_status="${4:-0}"
	local package_manager_status="${5:-0}"

	export MOCK_OS="$operating_system"
	export MOCK_ARCH="$architecture"
	export MOCK_CURL_STATUS="$curl_status"
	export MOCK_TAR_STATUS="$tar_status"
	export MOCK_PACKAGE_MANAGER_STATUS="$package_manager_status"

	write_mock_command "$MOCK_BIN/uname" \
		'case "${1:-}" in' \
		'	-s) printf "%s\n" "$MOCK_OS" ;;' \
		'	-m) printf "%s\n" "$MOCK_ARCH" ;;' \
		'	*) exit 1 ;;' \
		'esac'

	write_mock_command "$MOCK_BIN/curl" \
		'printf "curl %s\n" "$*" >> "$MOCK_LOG"' \
		'[[ "$MOCK_CURL_STATUS" -eq 0 ]] || exit "$MOCK_CURL_STATUS"' \
		'output_path=""' \
		'while (($#)); do' \
		'	if [[ "$1" == "-o" ]]; then output_path="$2"; shift 2; else shift; fi' \
		'done' \
		'[[ -n "$output_path" ]] || exit 2' \
		'printf "fake archive\n" > "$output_path"'

	write_mock_command "$MOCK_BIN/tar" \
		'printf "tar %s\n" "$*" >> "$MOCK_LOG"' \
		'[[ "$MOCK_TAR_STATUS" -eq 0 ]] || exit "$MOCK_TAR_STATUS"' \
		'[[ "${1:-}" == "-xzf" ]] || exit 2' \
		'shift 2' \
		'[[ "${1:-}" == "-C" ]] || exit 2' \
		'destination_directory="$2"' \
		'archive_root="shellcheck-v0.11.0"' \
		'mkdir -p "$destination_directory/$archive_root"' \
		'printf "%s\n" "#!/usr/bin/env bash" \' \
		'	"if [[ \"\${1:-}\" == \"--version\" ]]; then printf \"ShellCheck - shell script analysis tool version 0.11.0\\n\"; exit 0; fi" \' \
		'	"exit 0" > "$destination_directory/$archive_root/shellcheck"' \
		'chmod +x "$destination_directory/$archive_root/shellcheck"'

	write_mock_command "$MOCK_BIN/apt-get" \
		'printf "apt-get %s\n" "$*" >> "$MOCK_LOG"' \
		'exit "$MOCK_PACKAGE_MANAGER_STATUS"'

	write_mock_command "$MOCK_BIN/sudo" \
		'printf "sudo %s\n" "$*" >> "$MOCK_LOG"' \
		'exec "$@"'

	PATH="$MOCK_BIN:/usr/bin:/bin"
	export PATH
}

install_typescript_command_mocks() {
	local npm_status="${1:-0}"
	local filter_status="${2:-0}"

	if [[ -z "$SYSTEM_NODE_COMMAND" ]]; then
		fail_test 'Node.js is required to exercise TypeScript initialization'
		return 1
	fi

	export MOCK_NPM_STATUS="$npm_status"
	export MOCK_PNPM_FILTER_STATUS="$filter_status"
	export MOCK_NPX_STATUS="${MOCK_NPX_STATUS:-0}"
	export SYSTEM_NODE_COMMAND
	local typescript_declared="${2:-no}"
	local package_manager_value="${3:-}"

	export MOCK_NPM_STATUS="$npm_status"
	export MOCK_TYPESCRIPT_DECLARED="$typescript_declared"
	export MOCK_PACKAGE_MANAGER_VALUE="$package_manager_value"
	export MOCK_NPX_STATUS="${MOCK_NPX_STATUS:-0}"

	write_mock_command "$MOCK_BIN/pnpm-installed" \
		'printf "pnpm %s\n" "$*" >> "$MOCK_LOG"' \
		'[[ "${1:-}" == "--version" ]] || exit 2' \
		'printf "10.2.0\n"'

	write_mock_command "$MOCK_BIN/npm" \
		'printf "npm %s\n" "$*" >> "$MOCK_LOG"' \
		'case "$*" in' \
		'	"install --global pnpm")' \
		'		[[ "$MOCK_NPM_STATUS" -eq 0 ]] || exit "$MOCK_NPM_STATUS"' \
		'		cp "$MOCK_BIN/pnpm-installed" "$MOCK_BIN/pnpm"' \
		'		chmod +x "$MOCK_BIN/pnpm"' \
		'		;;' \
		'	"init --init-private --yes")' \
		'		[[ ! -e package.json ]] || exit 3' \
		'		printf "%s\n" "{\"name\":\"fixture\",\"private\":true}" > package.json' \
		'		;;' \
		'	"init --yes")' \
		'		[[ ! -e package.json ]] || exit 3' \
		'		printf "%s\n" "{\"name\":\"fixture\"}" > package.json' \
		'		;;' \
		'	*) exit 2 ;;' \
		'esac'
		'[[ "$*" == "install --global pnpm" ]] || exit 2' \
		'[[ "$MOCK_NPM_STATUS" -eq 0 ]] || exit "$MOCK_NPM_STATUS"' \
		'cp "$MOCK_BIN/pnpm-installed" "$MOCK_BIN/pnpm"' \
		'chmod +x "$MOCK_BIN/pnpm"'

	write_mock_command "$MOCK_BIN/pnpm" \
		'printf "pnpm %s\n" "$*" >> "$MOCK_LOG"' \
		'case "${1:-}" in' \
		'	--version) printf "10.2.0\n" ;;' \
		'	add)' \
		'		shift' \
		'		[[ "${1:-}" == "--save-dev" ]] || exit 4' \
		'		shift' \
		'		if [[ "${1:-}" == "--workspace-root" ]]; then shift; fi' \
		'		(($# > 0)) || exit 4' \
		'		"$SYSTEM_NODE_COMMAND" -e "const fs=require(\"fs\"); const path=require(\"path\"); const file=path.join(process.cwd(),\"package.json\"); const manifest=JSON.parse(fs.readFileSync(file,\"utf8\")); manifest.devDependencies=manifest.devDependencies||{}; for (const name of process.argv.slice(1)) manifest.devDependencies[name]=\"1.0.0\"; fs.writeFileSync(file, JSON.stringify(manifest,null,2)+\"\\n\");" "$@"' \
		'		mkdir -p node_modules/.bin' \
		'		for executable in tsc vitest; do printf "%s\n" "#!/usr/bin/env bash" "exit 0" > "node_modules/.bin/$executable"; chmod +x "node_modules/.bin/$executable"; done' \
		'		;;' \
		'	install)' \
		'		[[ "${2:-}" == "--prod=false" ]] || exit 5' \
		'		mkdir -p node_modules/.bin' \
		'		for executable in tsc vitest; do printf "%s\n" "#!/usr/bin/env bash" "exit 0" > "node_modules/.bin/$executable"; chmod +x "node_modules/.bin/$executable"; done' \
		'		;;' \
		'	--filter)' \
		'		[[ "${3:-}" == "--fail-if-no-match" && "${4:-}" == "exec" && "${5:-}" == "node" && "${6:-}" == "--version" ]] || exit 6' \
		'		[[ "$MOCK_PNPM_FILTER_STATUS" -eq 0 ]] || exit "$MOCK_PNPM_FILTER_STATUS"' \
		'		"$SYSTEM_NODE_COMMAND" --version' \
		'	init)' \
		'		[[ ! -e package.json ]] || exit 3' \
		'		printf "%s\n" "{\"name\":\"fixture\"}" > package.json' \
		'		;;' \
		'	add)' \
		'		[[ "$*" == "add --save-dev typescript" || "$*" == "add --save-dev --workspace-root typescript" ]] || exit 4' \
		'		printf "%s\n" "{\"name\":\"fixture\",\"devDependencies\":{\"typescript\":\"5.0.0\"}}" > package.json' \
		'		mkdir -p node_modules/.bin' \
		'		printf "%s\n" "#!/usr/bin/env bash" "exit 0" > node_modules/.bin/tsc' \
		'		chmod +x node_modules/.bin/tsc' \
		'		;;' \
		'	install)' \
		'		[[ "$*" == "install --prod=false" ]] || exit 5' \
		'		mkdir -p node_modules/.bin' \
		'		printf "%s\n" "#!/usr/bin/env bash" "exit 0" > node_modules/.bin/tsc' \
		'		chmod +x node_modules/.bin/tsc' \
		'		;;' \
		'	*) exit 2 ;;' \
		'esac'

	write_mock_command "$MOCK_BIN/npx" \
		'printf "npx %s\n" "$*" >> "$MOCK_LOG"' \
		'[[ "$*" == "tsc --init" ]] || exit 2' \
		'[[ "$MOCK_NPX_STATUS" -eq 0 ]] || exit "$MOCK_NPX_STATUS"' \
		'[[ -x node_modules/.bin/tsc ]] || exit 3' \
		'[[ ! -e tsconfig.json && ! -L tsconfig.json ]] || exit 4' \
		'printf "%s\n" "{\"compilerOptions\":{}}" > tsconfig.json'

	write_mock_command "$MOCK_BIN/node" \
		'exec "$SYSTEM_NODE_COMMAND" "$@"'
		'[[ "${1:-}" == "-e" ]] || exit 2' \
		'lookup="${3:-}"' \
		'case "$lookup" in' \
		'	package-manager) printf "%s" "$MOCK_PACKAGE_MANAGER_VALUE" ;;' \
		'	typescript-declared) printf "%s" "$MOCK_TYPESCRIPT_DECLARED" ;;' \
		'	*) exit 2 ;;' \
		'esac'
}

run_helper() {
	(
		cd "$PROJECT_ROOT"
		"$BASH" "$HELPER_DIRECTORY/language-tools.sh" "$@"
	)
}

test_no_arguments_print_usage_only() {
	local output=""

	prepare_fixture no-arguments
	install_command_mocks Linux x86_64

	output="$(run_helper)"
	assert_equal $'Usage:\n\tlanguage-tools.sh install <tool> [tool ...]\n\tlanguage-tools.sh init ts [path]\n\nAvailable tools:\n\tshell (ShellCheck): install\n\tts (pnpm / TypeScript): install, init [path]' "$output" 'no-argument invocation should print only Usage' || return 1
	assert_equal $'Usage:\n\tlanguage-tools.sh <install|init> <tool> [tool ...]\n\nAvailable tools:\n\tshell (ShellCheck): install\n\tts (pnpm / TypeScript): install, init' "$output" 'no-argument invocation should print only Usage' || return 1
	[[ ! -e "$HELPER_DIRECTORY/bin" ]] || fail_test 'Usage-only invocation should not create an installation directory' || return 1
	[[ ! -e "$HELPER_DIRECTORY/.gitignore" ]] || fail_test 'Usage-only invocation should not change helper .gitignore' || return 1
	assert_not_contains 'MYDEVSETUP DEV TOOLS' "$PROJECT_AGENTS_PATH" 'Usage-only invocation should not change AGENTS.md' || return 1
}

test_unknown_arguments_fail_before_side_effects() {
	local output=""
	local status=0

	prepare_fixture unknown-tool
	install_command_mocks Linux x86_64

	if output="$(run_helper install shell python 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'unknown tools should fail' || return 1
	[[ "$output" == *'Unsupported tool for install mode: python'* ]] || fail_test 'unknown tool error should identify the unsupported argument' || return 1
	assert_not_contains 'curl ' "$MOCK_LOG" 'unknown arguments should be rejected before downloading' || return 1
	assert_not_contains 'apt-get ' "$MOCK_LOG" 'unknown arguments should be rejected before global installation' || return 1
	[[ ! -e "$HELPER_DIRECTORY/bin" ]] || fail_test 'unknown arguments should not create an installation directory' || return 1
	[[ ! -e "$HELPER_DIRECTORY/.gitignore" ]] || fail_test 'unknown arguments should not change helper .gitignore' || return 1
	assert_not_contains 'MYDEVSETUP DEV TOOLS' "$PROJECT_AGENTS_PATH" 'unknown arguments should not change AGENTS.md' || return 1
}

test_shell_installs_pinned_local_binary_and_reuses_it() {
	local output=""
	local curl_count=""
	local shellcheck_path=""

	prepare_fixture local-install
	install_command_mocks Linux x86_64
	if ! git -C "$PROJECT_ROOT" init --quiet; then
		fail_test 'could not initialize a Git repository for ignore verification'
		return 1
	fi
	shellcheck_path="$HELPER_DIRECTORY/bin/shellcheck"

	if ! output="$(run_helper install shell shell 2>&1)"; then
		fail_test 'shell argument should install ShellCheck locally'
		return 1
	fi

	[[ -x "$shellcheck_path" ]] || fail_test 'project-local ShellCheck binary should be executable' || return 1
	[[ "$output" == *"$shellcheck_path"* ]] || fail_test 'install output should report the local binary path' || return 1
	assert_contains 'shellcheck-v0.11.0.linux.x86_64.tar.gz' "$MOCK_LOG" 'local install should fetch the pinned official Linux release' || return 1
	assert_not_contains 'apt-get ' "$MOCK_LOG" 'local install should not use the global fallback' || return 1
	assert_contains 'bin/' "$HELPER_DIRECTORY/.gitignore" 'local install should ignore the helper-local binary directory' || return 1
	assert_equal 1 "$(grep -Fxc -- 'bin/' "$HELPER_DIRECTORY/.gitignore")" 'local install should add one helper ignore entry' || return 1
	if ! git -C "$PROJECT_ROOT" check-ignore -q -- .dev/bin/shellcheck; then
		fail_test 'Git should ignore the ShellCheck binary using the helper-local .gitignore'
		return 1
	fi
	[[ ! -e "$PROJECT_ROOT/.gitignore" ]] || fail_test 'local install should not change the project-root .gitignore' || return 1
	assert_contains '# Project guidance' "$PROJECT_AGENTS_PATH" 'local install should preserve existing AGENTS.md content' || return 1
	assert_contains '- `ShellCheck`: `.dev/bin/shellcheck` - Use it to lint shell scripts when relevant.' "$PROJECT_AGENTS_PATH" 'local install should document the project binary for agents' || return 1

	curl_count="$(grep -c '^curl ' "$MOCK_LOG" || true)"
	assert_equal 1 "$curl_count" 'duplicate shell arguments should install only once' || return 1

	if ! output="$(run_helper install shell 2>&1)"; then
		fail_test 'an existing matching local ShellCheck should be reused'
		return 1
	fi
	curl_count="$(grep -c '^curl ' "$MOCK_LOG" || true)"
	assert_equal 1 "$curl_count" 'a matching local ShellCheck should not be downloaded again' || return 1
	assert_equal 1 "$(grep -Fxc -- '- `ShellCheck`: `.dev/bin/shellcheck` - Use it to lint shell scripts when relevant.' "$PROJECT_AGENTS_PATH")" 'repeated setup should keep one ShellCheck AGENTS entry' || return 1
	assert_equal 1 "$(grep -Fxc -- 'bin/' "$HELPER_DIRECTORY/.gitignore")" 'repeated setup should keep one helper ignore entry' || return 1
}

test_existing_helper_gitignore_is_preserved_when_local_path_is_added() {
	prepare_fixture existing-gitignore
	install_command_mocks Linux x86_64
	printf '%s\n' '# Existing helper ignores' > "$HELPER_DIRECTORY/.gitignore"
	printf '%s' 'cache/' >> "$HELPER_DIRECTORY/.gitignore"

	if ! run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		fail_test 'local installation should update an existing helper .gitignore'
		return 1
	fi

	assert_contains '# Existing helper ignores' "$HELPER_DIRECTORY/.gitignore" 'ignore update should preserve existing comments' || return 1
	assert_contains 'cache/' "$HELPER_DIRECTORY/.gitignore" 'ignore update should preserve existing entries' || return 1
	assert_contains 'bin/' "$HELPER_DIRECTORY/.gitignore" 'ignore update should add the helper-local binary directory' || return 1
	assert_equal 1 "$(grep -Fxc -- 'bin/' "$HELPER_DIRECTORY/.gitignore")" 'existing helper .gitignore should contain one ShellCheck entry' || return 1
	[[ ! -e "$PROJECT_ROOT/.gitignore" ]] || fail_test 'helper ignore update should not create a project-root .gitignore' || return 1
}

test_existing_managed_block_is_updated_without_touching_user_content() {
	prepare_fixture existing-managed-block
	install_command_mocks Linux x86_64
	printf '%s\n' \
		'# User guidance before tools' \
		'<!-- BEGIN MYDEVSETUP DEV TOOLS -->' \
		'## Installed development tools' \
		'- `ShellCheck`: `shellcheck` - stale command' \
		'- `ShellCheck`: `old-shellcheck` - duplicate entry' \
		'- `python`: `python3`' \
		'<!-- END MYDEVSETUP DEV TOOLS -->' \
		'# User guidance after tools' > "$PROJECT_AGENTS_PATH"

	if ! run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		fail_test 'local installation should update the existing managed block'
		return 1
	fi

	assert_contains '# User guidance before tools' "$PROJECT_AGENTS_PATH" 'managed-block update should preserve preceding user content' || return 1
	assert_contains '# User guidance after tools' "$PROJECT_AGENTS_PATH" 'managed-block update should preserve following user content' || return 1
	assert_contains '- `ShellCheck`: `.dev/bin/shellcheck` - Use it to lint shell scripts when relevant.' "$PROJECT_AGENTS_PATH" 'managed ShellCheck entry should use the current local command' || return 1
	assert_contains '- `python`: `python3`' "$PROJECT_AGENTS_PATH" 'other managed tool entries should be preserved' || return 1
	assert_not_contains 'old-shellcheck' "$PROJECT_AGENTS_PATH" 'stale duplicate ShellCheck entries should be removed' || return 1
	assert_equal 1 "$(grep -Fxc -- '- `ShellCheck`: `.dev/bin/shellcheck` - Use it to lint shell scripts when relevant.' "$PROJECT_AGENTS_PATH")" 'managed block should contain one ShellCheck entry' || return 1
}

test_existing_local_binary_updates_custom_agents_path() {
	local shellcheck_path=""
	local custom_agents_path=""

	prepare_fixture local-reuse-custom-agents
	install_command_mocks Linux x86_64
	shellcheck_path="$HELPER_DIRECTORY/bin/shellcheck"
	custom_agents_path="$FIXTURE_ROOT/custom/AGENTS.md"
	mkdir -p "$(dirname "$shellcheck_path")"
	printf '%s\n' '#!/usr/bin/env bash' 'printf "ShellCheck - shell script analysis tool version 0.11.0\n"' > "$shellcheck_path"
	chmod +x "$shellcheck_path"

	if ! DEV_TOOLS_AGENTS_PATH="$custom_agents_path" run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		fail_test "existing local ShellCheck should still update the selected AGENTS.md: $(<"$OUTPUT_LOG")"
		return 1
	fi

	[[ -f "$custom_agents_path" ]] || fail_test 'selected AGENTS.md should be created when missing' || return 1
	assert_contains '- `ShellCheck`: `.dev/bin/shellcheck` - Use it to lint shell scripts when relevant.' "$custom_agents_path" 'existing local binary should be registered in the selected AGENTS.md' || return 1
	assert_not_contains 'curl ' "$MOCK_LOG" 'matching local ShellCheck should not be downloaded again' || return 1
}

test_custom_helper_path_is_recorded_for_local_install() {
	local shellcheck_path=""

	prepare_fixture local-custom-helper-path
	HELPER_DIRECTORY="$PROJECT_ROOT/.custom tools"
	export HELPER_DIRECTORY
	mkdir -p "$HELPER_DIRECTORY"
	cp "$HELPER_TEMPLATE_PATH" "$HELPER_DIRECTORY/language-tools.sh"
	install_command_mocks Linux x86_64
	shellcheck_path="$HELPER_DIRECTORY/bin/shellcheck"

	if ! run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		fail_test 'custom helper directory should support ShellCheck installation'
		return 1
	fi

	[[ -x "$shellcheck_path" ]] || fail_test 'custom helper directory should contain the local ShellCheck binary' || return 1
	assert_contains 'bin/' "$HELPER_DIRECTORY/.gitignore" 'custom helper should get a local bin ignore rule' || return 1
	[[ ! -e "$PROJECT_ROOT/.gitignore" ]] || fail_test 'custom helper setup should not change the project-root .gitignore' || return 1
	if ! grep -Fq -- '- `ShellCheck`: `.custom\ tools/bin/shellcheck` - Use it to lint shell scripts when relevant.' "$PROJECT_AGENTS_PATH"; then
		fail_test "AGENTS.md should record the escaped custom local path: $(<"$PROJECT_AGENTS_PATH")"
		return 1
	fi
}

test_darwin_arm_uses_matching_local_asset() {
	prepare_fixture darwin-arm
	install_command_mocks Darwin arm64

	if ! run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		fail_test 'ShellCheck should install locally on supported macOS architecture'
		return 1
	fi

	assert_contains 'shellcheck-v0.11.0.darwin.aarch64.tar.gz' "$MOCK_LOG" 'macOS arm64 should select the matching official release asset' || return 1
}

test_unsupported_local_architecture_uses_global_package_manager() {
	prepare_fixture global-fallback
	install_command_mocks Linux ppc64le

	if ! run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		fail_test 'unsupported local architecture should use the global fallback'
		return 1
	fi

	assert_contains 'apt-get install -y shellcheck' "$MOCK_LOG" 'global fallback should install ShellCheck with the available system manager' || return 1
	assert_not_contains 'curl ' "$MOCK_LOG" 'global fallback should not download an unsupported local release' || return 1
	assert_contains '- `ShellCheck`: `shellcheck` - Use it to lint shell scripts when relevant.' "$PROJECT_AGENTS_PATH" 'global installation should document its command for agents' || return 1
	[[ ! -e "$HELPER_DIRECTORY/.gitignore" ]] || fail_test 'global fallback should not create a helper-local ignore entry' || return 1
}

test_local_download_failure_does_not_fall_back_globally() {
	local status=0
	local agents_snapshot=""

	prepare_fixture local-download-failure
	install_command_mocks Linux x86_64 22
	agents_snapshot="$FIXTURE_ROOT/agents.before"
	cp "$PROJECT_AGENTS_PATH" "$agents_snapshot"

	if run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'local download failure should be reported' || return 1
	assert_contains 'curl ' "$MOCK_LOG" 'local installation should attempt the official release download' || return 1
	assert_not_contains 'apt-get ' "$MOCK_LOG" 'local download failure must not trigger global fallback' || return 1
	cmp -s "$agents_snapshot" "$PROJECT_AGENTS_PATH" || fail_test 'failed ShellCheck setup should not change AGENTS.md' || return 1
	[[ ! -e "$HELPER_DIRECTORY/.gitignore" ]] || fail_test 'failed local setup should not change helper .gitignore' || return 1
}

test_gitignore_update_failure_is_explicit_after_install() {
	local status=0
	local shellcheck_path=""
	local external_gitignore=""

	prepare_fixture invalid-gitignore
	install_command_mocks Linux x86_64
	shellcheck_path="$HELPER_DIRECTORY/bin/shellcheck"
	external_gitignore="$FIXTURE_ROOT/external.gitignore"
	printf '%s\n' '# Preserve this file' > "$external_gitignore"
	ln -s "$external_gitignore" "$HELPER_DIRECTORY/.gitignore"

	if run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'helper .gitignore update failure should fail the setup command' || return 1
	assert_contains 'Cannot safely update helper .gitignore' "$OUTPUT_LOG" 'unsafe helper .gitignore target should be reported' || return 1
	[[ -x "$shellcheck_path" ]] || fail_test 'successful ShellCheck installation should remain after helper .gitignore update failure' || return 1
	assert_not_contains 'MYDEVSETUP DEV TOOLS' "$PROJECT_AGENTS_PATH" 'helper .gitignore failure should prevent the AGENTS.md update' || return 1
	assert_equal '# Preserve this file' "$(<"$external_gitignore")" 'helper ignore update should not modify a symlink target' || return 1
}

test_helper_outside_project_root_does_not_create_gitignore() {
	prepare_fixture external-helper
	HELPER_DIRECTORY="$FIXTURE_ROOT/external-helper"
	export HELPER_DIRECTORY
	mkdir -p "$HELPER_DIRECTORY"
	cp "$HELPER_TEMPLATE_PATH" "$HELPER_DIRECTORY/language-tools.sh"
	install_command_mocks Linux x86_64

	if ! run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		fail_test 'local setup should work with a helper outside the project root'
		return 1
	fi

	[[ -x "$HELPER_DIRECTORY/bin/shellcheck" ]] || fail_test 'external helper should receive the local ShellCheck binary' || return 1
	[[ ! -e "$HELPER_DIRECTORY/.gitignore" ]] || fail_test 'external helper should not receive a project ignore file' || return 1
	[[ ! -e "$PROJECT_ROOT/.gitignore" ]] || fail_test 'external helper setup should not change the project-root .gitignore' || return 1
}

test_global_package_manager_failure_is_reported() {
	local status=0

	prepare_fixture global-install-failure
	install_command_mocks Linux ppc64le 0 0 7

	if run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'global package manager failure should be reported' || return 1
	assert_contains 'apt-get install -y shellcheck' "$MOCK_LOG" 'global fallback should invoke the selected manager' || return 1
	assert_contains 'failed' "$OUTPUT_LOG" 'global installation failure should be surfaced to the user' || return 1
	assert_not_contains 'MYDEVSETUP DEV TOOLS' "$PROJECT_AGENTS_PATH" 'failed global installation should not change AGENTS.md' || return 1
}

test_agents_update_failure_is_explicit_after_install() {
	local status=0
	local shellcheck_path=""

	prepare_fixture invalid-agents-block
	install_command_mocks Linux x86_64
	shellcheck_path="$HELPER_DIRECTORY/bin/shellcheck"
	printf '%s\n' \
		'<!-- BEGIN MYDEVSETUP DEV TOOLS -->' \
		'## Installed development tools' > "$PROJECT_AGENTS_PATH"

	if run_helper install shell > "$OUTPUT_LOG" 2>&1; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'AGENTS.md update failure should fail the setup command' || return 1
	assert_contains 'Cannot update incomplete AGENTS.md managed block' "$OUTPUT_LOG" 'invalid managed block should be reported' || return 1
	[[ -x "$shellcheck_path" ]] || fail_test 'successful ShellCheck installation should remain after AGENTS.md update failure' || return 1
	assert_not_contains '- `ShellCheck`:' "$PROJECT_AGENTS_PATH" 'failed AGENTS.md update should not write a partial ShellCheck entry' || return 1
	assert_contains 'bin/' "$HELPER_DIRECTORY/.gitignore" 'helper .gitignore update should precede the AGENTS.md update' || return 1
}

test_legacy_tool_syntax_is_rejected_before_side_effects() {
	local output=""
	local status=0

	prepare_fixture legacy-syntax
	install_command_mocks Linux x86_64

	if output="$(run_helper shell 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'legacy tool-only syntax should fail' || return 1
	[[ "$output" == *'Unsupported mode: shell'* ]] || fail_test 'legacy syntax error should identify the missing mode' || return 1
	assert_not_contains 'curl ' "$MOCK_LOG" 'legacy syntax should fail before downloading' || return 1
	assert_not_contains 'apt-get ' "$MOCK_LOG" 'legacy syntax should fail before global installation' || return 1
}

test_missing_tool_fails_before_side_effects() {
	local output=""
	local status=0

	prepare_fixture missing-tool
	install_command_mocks Linux x86_64

	if output="$(run_helper install 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'mode without a tool should fail' || return 1
	[[ "$output" == *'requires at least one tool'* ]] || fail_test 'missing target error should explain the requirement' || return 1
	assert_not_contains 'curl ' "$MOCK_LOG" 'missing target should fail before downloading' || return 1
}

test_unsupported_mode_tool_pair_fails_before_side_effects() {
	local output=""
	local status=0

	prepare_fixture unsupported-mode-tool
	install_command_mocks Linux x86_64

	if output="$(run_helper init shell ts 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'init shell should fail' || return 1
	[[ "$output" == *'Unsupported tool for init mode: shell'* ]] || fail_test 'unsupported mode/tool error should identify the tool' || return 1
	assert_not_contains 'curl ' "$MOCK_LOG" 'unsupported mode/tool pair should fail before downloading' || return 1
	assert_not_contains 'npm ' "$MOCK_LOG" 'unsupported mode/tool pair should fail before installing pnpm' || return 1
	assert_not_contains 'pnpm ' "$MOCK_LOG" 'unsupported mode/tool pair should fail before project setup' || return 1
}

test_install_ts_installs_pnpm_only_when_missing() {
	local npm_count=""

	prepare_fixture install-ts
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	rm -- "$MOCK_BIN/pnpm"

	if ! run_helper install ts > "$OUTPUT_LOG" 2>&1; then
		fail_test "install ts should provision pnpm: $(<"$OUTPUT_LOG")"
		return 1
	fi

	[[ -x "$MOCK_BIN/pnpm" ]] || fail_test 'npm installation should make pnpm available' || return 1
	assert_contains 'npm install --global pnpm' "$MOCK_LOG" 'pnpm should be installed through npm only when missing' || return 1
	assert_not_contains 'pnpm init' "$MOCK_LOG" 'install ts should not initialize a project' || return 1
	assert_not_contains 'npx ' "$MOCK_LOG" 'install ts should not initialize TypeScript' || return 1

	if ! run_helper install ts > "$OUTPUT_LOG" 2>&1; then
		fail_test 'an existing pnpm installation should be reused'
		return 1
	fi
	npm_count="$(grep -c '^npm ' "$MOCK_LOG" || true)"
	assert_equal 1 "$npm_count" 'repeated install ts should not reinstall pnpm' || return 1
}

test_install_ts_reports_npm_failure() {
	local status=0

	prepare_fixture install-ts-failure
	install_command_mocks Linux x86_64
	install_typescript_command_mocks 7
	rm -- "$MOCK_BIN/pnpm"

	if run_helper install ts > "$OUTPUT_LOG" 2>&1; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'failed npm installation should fail install ts' || return 1
	assert_contains 'npm install --global pnpm' "$MOCK_LOG" 'pnpm installation should use npm' || return 1
	assert_contains 'pnpm installation via npm failed' "$OUTPUT_LOG" 'npm failure should be explicit' || return 1
	[[ ! -e "$MOCK_BIN/pnpm" ]] || fail_test 'failed npm installation should not report an installed pnpm' || return 1
}

test_install_ts_requires_npm_when_pnpm_is_missing() {
	local output=""
	local status=0

	prepare_fixture install-ts-no-npm
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	rm -- "$MOCK_BIN/pnpm" "$MOCK_BIN/npm"

	if output="$(PATH="$MOCK_BIN" run_helper install ts 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'install ts should fail when npm is unavailable' || return 1
	[[ "$output" == *'npm is required to install pnpm'* ]] || fail_test 'missing npm should be reported explicitly' || return 1
	assert_not_contains 'pnpm ' "$MOCK_LOG" 'missing npm should not run project setup' || return 1
}

test_init_ts_creates_only_missing_project_setup() {
	prepare_fixture init-ts-new
	install_command_mocks Linux x86_64
	install_typescript_command_mocks

	if ! run_helper init ts > "$OUTPUT_LOG" 2>&1; then
		fail_test "init ts should initialize a workspace-root TypeScript project: $(<"$OUTPUT_LOG")"
		return 1
	fi

	[[ -f "$PROJECT_ROOT/package.json" ]] || fail_test 'npm init should create package.json' || return 1
	[[ -f "$PROJECT_ROOT/pnpm-workspace.yaml" ]] || fail_test 'init ts should create the default workspace file' || return 1
	[[ -f "$PROJECT_ROOT/tsconfig.base.json" ]] || fail_test 'init ts should create the shared TypeScript config' || return 1
	[[ -x "$PROJECT_ROOT/node_modules/.bin/tsc" ]] || fail_test 'TypeScript should be installed as a project dependency' || return 1
	[[ -f "$PROJECT_ROOT/tsconfig.json" ]] || fail_test 'npx tsc --init should create tsconfig.json' || return 1
	assert_valid_json "$PROJECT_ROOT/package.json" 'workspace-root package.json should remain valid JSON' || return 1
	assert_valid_json "$PROJECT_ROOT/tsconfig.base.json" 'shared tsconfig should be valid JSON' || return 1
	assert_valid_json "$PROJECT_ROOT/tsconfig.json" 'workspace-root tsconfig should be valid JSON' || return 1
	assert_contains 'npm init --init-private --yes' "$MOCK_LOG" 'a new workspace-root manifest should use private npm initialization' || return 1
	assert_contains 'pnpm add --save-dev --workspace-root typescript @types/node vitest happy-dom @vitest/coverage-v8' "$MOCK_LOG" 'the workspace root should receive all required dev dependencies' || return 1
	assert_contains "  - 'apps/*'" "$PROJECT_ROOT/pnpm-workspace.yaml" 'the default workspace should include apps' || return 1
	assert_contains "  - 'packages/*'" "$PROJECT_ROOT/pnpm-workspace.yaml" 'the default workspace should include packages' || return 1
	assert_contains '"private": true' "$PROJECT_ROOT/package.json" 'a new workspace-root manifest should be private' || return 1
	assert_contains '"extends": "./tsconfig.base.json"' "$PROJECT_ROOT/tsconfig.json" 'the root TypeScript config should extend the shared config' || return 1
	assert_contains '"noEmit": true' "$PROJECT_ROOT/tsconfig.base.json" 'the shared TypeScript config should suppress JavaScript output' || return 1
	assert_contains '"types": [' "$PROJECT_ROOT/tsconfig.base.json" 'the shared config should explicitly configure Node types' || return 1
	assert_contains '"noEmit": true' "$PROJECT_ROOT/tsconfig.json" 'the target TypeScript config should suppress JavaScript output' || return 1
	assert_contains '"node"' "$PROJECT_ROOT/tsconfig.json" 'the target TypeScript config should include Node types' || return 1
	assert_contains '"test": "vitest run"' "$PROJECT_ROOT/package.json" 'the test script should use Vitest' || return 1
	assert_contains '"test:watch": "vitest"' "$PROJECT_ROOT/package.json" 'the watch script should use Vitest' || return 1
	assert_contains '"test:coverage": "vitest run --coverage"' "$PROJECT_ROOT/package.json" 'the coverage script should use Vitest' || return 1
		fail_test "init ts should initialize a new TypeScript project: $(<"$OUTPUT_LOG")"
		return 1
	fi

	[[ -f "$PROJECT_ROOT/package.json" ]] || fail_test 'pnpm init should create package.json' || return 1
	[[ -x "$PROJECT_ROOT/node_modules/.bin/tsc" ]] || fail_test 'TypeScript should be installed as a project dependency' || return 1
	[[ -f "$PROJECT_ROOT/tsconfig.json" ]] || fail_test 'npx tsc --init should create tsconfig.json' || return 1
	assert_contains 'pnpm init' "$MOCK_LOG" 'missing package.json should trigger pnpm init' || return 1
	assert_contains 'pnpm add --save-dev typescript' "$MOCK_LOG" 'TypeScript should be added as a dev dependency when missing' || return 1
	assert_contains 'npx tsc --init' "$MOCK_LOG" 'missing tsconfig.json should use npx tsc --init' || return 1
	assert_not_contains 'npm install --global pnpm' "$MOCK_LOG" 'init ts must not install pnpm' || return 1
}

test_init_ts_requires_pnpm_without_installing_it() {
	local output=""
	local status=0

	prepare_fixture init-ts-no-pnpm
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	rm -- "$MOCK_BIN/pnpm"

	if output="$(PATH="$MOCK_BIN" run_helper init ts 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'init ts should require pnpm' || return 1
	[[ "$output" == *'pnpm is required; run install ts first'* ]] || fail_test 'missing pnpm should explain how to proceed' || return 1
	[[ ! -e "$PROJECT_ROOT/package.json" ]] || fail_test 'init without pnpm should not create package.json' || return 1
	assert_not_contains 'npm ' "$MOCK_LOG" 'init ts must not install pnpm' || return 1
}

test_init_ts_preserves_existing_manifest_and_configuration() {
	local package_snapshot=""
	local tsconfig_snapshot=""
	local base_config_snapshot=""
	local package_json=""
	local tsconfig_json=""
	local base_config=""

	prepare_fixture init-ts-existing
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	package_json="$PROJECT_ROOT/package.json"
	tsconfig_json="$PROJECT_ROOT/tsconfig.json"
	base_config="$PROJECT_ROOT/tsconfig.base.json"
	printf '%s\n' '{"name":"existing","packageManager":"pnpm@10.2.0","devDependencies":{"typescript":"5.0.0"},"scripts":{"build":"tsc"}}' > "$package_json"
	printf '%s\n' '{"compilerOptions":{"strict":true}}' > "$tsconfig_json"
	printf '%s\n' '{"compilerOptions":{"module":"commonjs"}}' > "$base_config"
	mkdir -p "$PROJECT_ROOT/node_modules/.bin"
	printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$PROJECT_ROOT/node_modules/.bin/tsc"
	chmod +x "$PROJECT_ROOT/node_modules/.bin/tsc"
	tsconfig_snapshot="$FIXTURE_ROOT/tsconfig.before"
	base_config_snapshot="$FIXTURE_ROOT/tsconfig-base.before"
	cp "$tsconfig_json" "$tsconfig_snapshot"
	cp "$base_config" "$base_config_snapshot"

	if ! run_helper init ts > "$OUTPUT_LOG" 2>&1; then
		fail_test "init ts should extend an existing setup without overwriting it: $(<"$OUTPUT_LOG")"
		return 1
	fi

	package_snapshot="$FIXTURE_ROOT/package.after-first-init"
	cp "$package_json" "$package_snapshot"

	local package_json=""
	local tsconfig_json=""

	prepare_fixture init-ts-existing
	install_command_mocks Linux x86_64
	install_typescript_command_mocks 0 yes pnpm@10.2.0
	package_json="$PROJECT_ROOT/package.json"
	tsconfig_json="$PROJECT_ROOT/tsconfig.json"
	printf '%s\n' '{"name":"existing","packageManager":"pnpm@10.2.0","devDependencies":{"typescript":"5.0.0"}}' > "$package_json"
	printf '%s\n' '{"compilerOptions":{"strict":true}}' > "$tsconfig_json"
	mkdir -p "$PROJECT_ROOT/node_modules/.bin"
	printf '%s\n' '#!/usr/bin/env bash' 'exit 0' > "$PROJECT_ROOT/node_modules/.bin/tsc"
	chmod +x "$PROJECT_ROOT/node_modules/.bin/tsc"
	package_snapshot="$FIXTURE_ROOT/package.before"
	tsconfig_snapshot="$FIXTURE_ROOT/tsconfig.before"
	cp "$package_json" "$package_snapshot"
	cp "$tsconfig_json" "$tsconfig_snapshot"

	if ! run_helper init ts > "$OUTPUT_LOG" 2>&1; then
		fail_test "init ts should be idempotent for an existing setup: $(<"$OUTPUT_LOG")"
		return 1
	fi

	if ! run_helper init ts > "$OUTPUT_LOG" 2>&1; then
		fail_test 'repeated init ts should succeed'
		return 1
	fi

	cmp -s "$package_snapshot" "$package_json" || fail_test 'repeated init ts should not change an initialized package.json' || return 1
	cmp -s "$tsconfig_snapshot" "$tsconfig_json" || fail_test 'init ts should preserve an existing tsconfig.json' || return 1
	cmp -s "$base_config_snapshot" "$base_config" || fail_test 'init ts should preserve an existing shared tsconfig' || return 1
	assert_not_contains 'npm init ' "$MOCK_LOG" 'existing package.json should not be reinitialized' || return 1
	assert_contains 'pnpm add --save-dev --workspace-root @types/node vitest happy-dom @vitest/coverage-v8' "$MOCK_LOG" 'only missing dev dependencies should be added' || return 1
	assert_contains '"build": "tsc"' "$package_json" 'existing scripts should be preserved' || return 1
	cmp -s "$package_snapshot" "$package_json" || fail_test 'init ts should preserve an existing package.json' || return 1
	cmp -s "$tsconfig_snapshot" "$tsconfig_json" || fail_test 'init ts should preserve an existing tsconfig.json' || return 1
	assert_not_contains 'pnpm init' "$MOCK_LOG" 'existing package.json should not be reinitialized' || return 1
	assert_not_contains 'pnpm add ' "$MOCK_LOG" 'existing TypeScript dependency should not be moved or re-added' || return 1
	assert_not_contains 'pnpm install ' "$MOCK_LOG" 'installed local TypeScript should not trigger package installation' || return 1
	assert_not_contains 'npx ' "$MOCK_LOG" 'existing tsconfig.json should not be regenerated' || return 1
}

test_init_ts_installs_declared_typescript_before_running_npx() {
	prepare_fixture init-ts-install-declared
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	printf '%s\n' '{"name":"existing","packageManager":"pnpm@10.2.0","devDependencies":{"typescript":"5.0.0","@types/node":"22.0.0","vitest":"2.0.0","happy-dom":"15.0.0","@vitest/coverage-v8":"2.0.0"}}' > "$PROJECT_ROOT/package.json"
	install_typescript_command_mocks 0 yes pnpm@10.2.0
	printf '%s\n' '{"name":"existing","packageManager":"pnpm@10.2.0","devDependencies":{"typescript":"5.0.0"}}' > "$PROJECT_ROOT/package.json"

	if ! run_helper init ts > "$OUTPUT_LOG" 2>&1; then
		fail_test "init ts should install declared TypeScript before npx: $(<"$OUTPUT_LOG")"
		return 1
	fi

	assert_contains 'pnpm install --prod=false' "$MOCK_LOG" 'declared but missing TypeScript should be installed through pnpm' || return 1
	assert_contains 'npx tsc --init' "$MOCK_LOG" 'npx should run after the project compiler is available' || return 1
	[[ -x "$PROJECT_ROOT/node_modules/.bin/tsc" ]] || fail_test 'pnpm install should make the project compiler available' || return 1
}

test_init_ts_rejects_foreign_package_manager_before_side_effects() {
	local output=""
	local status=0
	local package_snapshot=""

	prepare_fixture init-ts-foreign-manager
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	install_typescript_command_mocks 0 no npm@10.0.0
	printf '%s\n' '{"name":"existing","packageManager":"npm@10.0.0"}' > "$PROJECT_ROOT/package.json"
	printf '%s\n' '{}' > "$PROJECT_ROOT/package-lock.json"
	package_snapshot="$FIXTURE_ROOT/package.before"
	cp "$PROJECT_ROOT/package.json" "$package_snapshot"

	if output="$(run_helper init ts 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'init ts should reject a project managed by another package manager' || return 1
	[[ "$output" == *'another package manager'* ]] || fail_test 'package manager conflict should be reported explicitly' || return 1
	cmp -s "$package_snapshot" "$PROJECT_ROOT/package.json" || fail_test 'conflict rejection should preserve package.json' || return 1
	assert_not_contains 'npm init ' "$MOCK_LOG" 'conflict rejection should precede npm init' || return 1
	assert_not_contains 'pnpm add ' "$MOCK_LOG" 'conflict rejection should precede dependency changes' || return 1
	assert_not_contains 'npx ' "$MOCK_LOG" 'conflict rejection should precede tsconfig generation' || return 1
	[[ ! -e "$PROJECT_ROOT/pnpm-workspace.yaml" ]] || fail_test 'manager conflicts should be detected before workspace creation' || return 1
}

test_init_ts_bootstraps_child_target() {
	local child_target=""
	local child_manifest=""

	prepare_fixture init-ts-child
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	child_target="$PROJECT_ROOT/apps/web"
	child_manifest="$child_target/package.json"

	if ! run_helper init ts apps/web > "$OUTPUT_LOG" 2>&1; then
		fail_test "init ts should bootstrap a child workspace target: $(<"$OUTPUT_LOG")"
		return 1
	fi

	[[ -d "$child_target" ]] || fail_test 'a missing target directory should be created' || return 1
	[[ -f "$PROJECT_ROOT/pnpm-workspace.yaml" ]] || fail_test 'child initialization should create the default workspace file' || return 1
	[[ -f "$PROJECT_ROOT/tsconfig.base.json" ]] || fail_test 'child initialization should create the shared root config' || return 1
	[[ -f "$child_manifest" ]] || fail_test 'npm init should create the child manifest' || return 1
	[[ -f "$child_target/tsconfig.json" ]] || fail_test 'npx should create the child TypeScript config' || return 1
	[[ -x "$child_target/node_modules/.bin/tsc" ]] || fail_test 'the child target should receive its TypeScript dependencies' || return 1
	assert_valid_json "$child_manifest" 'child package.json should remain valid JSON' || return 1
	assert_valid_json "$child_target/tsconfig.json" 'child tsconfig should be valid JSON' || return 1
	[[ ! -e "$PROJECT_ROOT/package.json" ]] || fail_test 'child initialization should not create a root package manifest' || return 1
	assert_contains 'npm init --yes' "$MOCK_LOG" 'a new child manifest should use non-private npm initialization' || return 1
	assert_contains 'pnpm --filter ./apps/web --fail-if-no-match exec node --version' "$MOCK_LOG" 'child targets should be checked against workspace patterns' || return 1
	assert_contains 'pnpm add --save-dev typescript @types/node vitest happy-dom @vitest/coverage-v8' "$MOCK_LOG" 'the child should receive the selected dev dependencies' || return 1
	assert_not_contains '"private": true' "$child_manifest" 'child package manifests should not be marked private automatically' || return 1
	assert_contains '"extends": "../../tsconfig.base.json"' "$child_target/tsconfig.json" 'child TypeScript config should extend the root config' || return 1
	assert_contains '"test:coverage": "vitest run --coverage"' "$child_manifest" 'child package scripts should include coverage testing' || return 1
	assert_not_contains 'vitest.config' "$MOCK_LOG" 'initialization should not generate a Vitest config' || return 1
}

test_init_ts_preserves_workspace_file_and_rejects_unmatched_target() {
	local workspace_file=""
	local workspace_snapshot=""
	local child_manifest=""
	local output=""
	local status=0

	prepare_fixture init-ts-workspace-mismatch
	install_command_mocks Linux x86_64
	install_typescript_command_mocks 0 1
	workspace_file="$PROJECT_ROOT/pnpm-workspace.yaml"
	workspace_snapshot="$FIXTURE_ROOT/workspace.before"
	child_manifest="$PROJECT_ROOT/apps/web/package.json"
	printf '%s\n' 'packages:' '  - "packages/*"' > "$workspace_file"
	cp "$workspace_file" "$workspace_snapshot"

	if output="$(run_helper init ts apps/web 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'targets outside workspace patterns should fail' || return 1
	[[ "$output" == *'workspace'* ]] || fail_test 'workspace mismatch should be reported explicitly' || return 1
	cmp -s "$workspace_snapshot" "$workspace_file" || fail_test 'existing workspace configuration should be preserved' || return 1
	[[ ! -e "$child_manifest" ]] || fail_test 'workspace mismatch should be detected before npm init' || return 1
	assert_not_contains 'npm init ' "$MOCK_LOG" 'workspace mismatch should precede manifest initialization' || return 1
	assert_not_contains 'pnpm add ' "$MOCK_LOG" 'workspace mismatch should precede dependency changes' || return 1
}

test_init_ts_replaces_only_the_npm_test_placeholder() {
	local package_json=""

	prepare_fixture init-ts-test-scripts
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	package_json="$PROJECT_ROOT/package.json"
	printf '%s\n' '{"name":"existing","packageManager":"pnpm@10.2.0","scripts":{"test":"echo \"Error: no test specified\" && exit 1","build":"tsc"}}' > "$package_json"

	if ! run_helper init ts > "$OUTPUT_LOG" 2>&1; then
		fail_test "init ts should add Vitest scripts and replace npm's placeholder: $(<"$OUTPUT_LOG")"
		return 1
	fi

	assert_contains '"test": "vitest run"' "$package_json" 'npm generated placeholder should be replaced by Vitest' || return 1
	assert_contains '"test:watch": "vitest"' "$package_json" 'missing watch script should be added' || return 1
	assert_contains '"test:coverage": "vitest run --coverage"' "$package_json" 'missing coverage script should be added' || return 1
	assert_contains '"build": "tsc"' "$package_json" 'unrelated existing scripts should be preserved' || return 1
	assert_not_contains 'Error: no test specified' "$package_json" 'the npm placeholder should not remain' || return 1
}

test_init_ts_rejects_root_package_manager_conflict_for_child() {
	local output=""
	local status=0
	local root_manifest=""

	prepare_fixture init-ts-child-foreign-root
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	root_manifest="$PROJECT_ROOT/package.json"
	printf '%s\n' 'packages:' '  - "apps/*"' > "$PROJECT_ROOT/pnpm-workspace.yaml"
	printf '%s\n' '{"name":"root","packageManager":"yarn@4.0.0"}' > "$root_manifest"

	if output="$(run_helper init ts apps/web 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'child initialization should reject a foreign root package manager' || return 1
	[[ "$output" == *'another package manager'* ]] || fail_test 'root manager conflict should be reported explicitly' || return 1
	[[ ! -e "$PROJECT_ROOT/apps" ]] || fail_test 'root manager conflict should be detected before creating the child directory' || return 1
	assert_not_contains 'npm init ' "$MOCK_LOG" 'root manager conflict should precede npm init' || return 1
	assert_not_contains 'pnpm add ' "$MOCK_LOG" 'root manager conflict should precede dependency changes' || return 1
}

test_init_ts_rejects_extra_path_arguments_before_side_effects() {
	local output=""
	local status=0

	prepare_fixture init-ts-extra-arguments
	install_command_mocks Linux x86_64
	install_typescript_command_mocks

	if output="$(run_helper init ts apps/web extra 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'init ts should reject more than one target path' || return 1
	[[ "$output" == *'at most one target directory path'* ]] || fail_test 'extra arguments should be reported explicitly' || return 1
	assert_not_contains 'pnpm ' "$MOCK_LOG" 'invalid target arguments should fail before package-manager commands' || return 1
	[[ ! -e "$PROJECT_ROOT/pnpm-workspace.yaml" ]] || fail_test 'invalid target arguments should not create a workspace file' || return 1
}

test_init_ts_preserves_custom_test_script() {
	local package_json=""

	prepare_fixture init-ts-custom-test
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	package_json="$PROJECT_ROOT/package.json"
	printf '%s\n' '{"name":"existing","packageManager":"pnpm@10.2.0","scripts":{"test":"node custom-test.js","test:watch":"custom-watch","build":"tsc"}}' > "$package_json"

	if ! run_helper init ts > "$OUTPUT_LOG" 2>&1; then
		fail_test "init ts should preserve user scripts: $(<"$OUTPUT_LOG")"
		return 1
	fi

	assert_contains '"test": "node custom-test.js"' "$package_json" 'custom test scripts should not be replaced' || return 1
	assert_contains '"test:watch": "custom-watch"' "$package_json" 'existing watch scripts should not be replaced' || return 1
	assert_contains '"test:coverage": "vitest run --coverage"' "$package_json" 'missing coverage scripts should be added' || return 1
	assert_contains '"build": "tsc"' "$package_json" 'unrelated scripts should remain unchanged' || return 1
}

test_init_ts_rejects_targets_outside_workspace_root() {
	local outside_target=""
	local output=""
	local status=0

	prepare_fixture init-ts-outside-workspace
	install_command_mocks Linux x86_64
	install_typescript_command_mocks
	outside_target="$FIXTURE_ROOT/outside"

	if output="$(run_helper init ts ../outside 2>&1)"; then
		status=0
	else
		status="$?"
	fi

	[[ "$status" -eq 1 ]] || fail_test 'targets outside the workspace root should fail' || return 1
	[[ "$output" == *'must be inside the workspace root'* ]] || fail_test 'out-of-root targets should be reported explicitly' || return 1
	[[ ! -e "$outside_target" ]] || fail_test 'out-of-root targets should not be created' || return 1
	[[ ! -e "$PROJECT_ROOT/pnpm-workspace.yaml" ]] || fail_test 'out-of-root targets should fail before workspace creation' || return 1
	assert_not_contains 'pnpm add ' "$MOCK_LOG" 'out-of-root targets should fail before dependency changes' || return 1
	assert_not_contains 'pnpm --filter ' "$MOCK_LOG" 'out-of-root targets should fail before workspace validation' || return 1
	assert_not_contains 'pnpm init' "$MOCK_LOG" 'conflict rejection should precede pnpm init' || return 1
	assert_not_contains 'pnpm add ' "$MOCK_LOG" 'conflict rejection should precede dependency changes' || return 1
	assert_not_contains 'npx ' "$MOCK_LOG" 'conflict rejection should precede tsconfig generation' || return 1
}

run_test() {
	local test_name="$1"
	local test_function="$2"

	if "$test_function"; then
		PASS_COUNT=$((PASS_COUNT + 1))
		printf '[PASS] %s\n' "$test_name"
	else
		exit 1
	fi
}

run_test 'no arguments print Usage only' test_no_arguments_print_usage_only
run_test 'unknown tools fail before side effects' test_unknown_arguments_fail_before_side_effects
run_test 'legacy tool-only syntax is rejected before side effects' test_legacy_tool_syntax_is_rejected_before_side_effects
run_test 'missing tool fails before side effects' test_missing_tool_fails_before_side_effects
run_test 'unsupported mode/tool pair fails before side effects' test_unsupported_mode_tool_pair_fails_before_side_effects
run_test 'shell installs and reuses pinned local binary' test_shell_installs_pinned_local_binary_and_reuses_it
run_test 'existing helper .gitignore is preserved when the local path is added' test_existing_helper_gitignore_is_preserved_when_local_path_is_added
run_test 'existing managed block is updated without touching user content' test_existing_managed_block_is_updated_without_touching_user_content
run_test 'existing local binary updates custom AGENTS.md' test_existing_local_binary_updates_custom_agents_path
run_test 'custom helper path is recorded for local install' test_custom_helper_path_is_recorded_for_local_install
run_test 'Darwin arm selects local release' test_darwin_arm_uses_matching_local_asset
run_test 'unsupported architecture uses global package manager' test_unsupported_local_architecture_uses_global_package_manager
run_test 'local download failure does not use global fallback' test_local_download_failure_does_not_fall_back_globally
run_test 'helper .gitignore update failure is explicit after installation' test_gitignore_update_failure_is_explicit_after_install
run_test 'helper outside project root does not create an ignore file' test_helper_outside_project_root_does_not_create_gitignore
run_test 'global package-manager failure is explicit' test_global_package_manager_failure_is_reported
run_test 'AGENTS.md update failure is explicit after installation' test_agents_update_failure_is_explicit_after_install
run_test 'install ts installs pnpm only when missing' test_install_ts_installs_pnpm_only_when_missing
run_test 'install ts reports npm failure' test_install_ts_reports_npm_failure
run_test 'install ts requires npm when pnpm is missing' test_install_ts_requires_npm_when_pnpm_is_missing
run_test 'init ts creates only missing project setup' test_init_ts_creates_only_missing_project_setup
run_test 'init ts requires pnpm without installing it' test_init_ts_requires_pnpm_without_installing_it
run_test 'init ts preserves existing manifest and configuration' test_init_ts_preserves_existing_manifest_and_configuration
run_test 'init ts installs declared TypeScript before running npx' test_init_ts_installs_declared_typescript_before_running_npx
run_test 'init ts rejects foreign package manager before side effects' test_init_ts_rejects_foreign_package_manager_before_side_effects
run_test 'init ts bootstraps a child target' test_init_ts_bootstraps_child_target
run_test 'init ts preserves workspace configuration and rejects unmatched targets' test_init_ts_preserves_workspace_file_and_rejects_unmatched_target
run_test 'init ts replaces only the npm test placeholder' test_init_ts_replaces_only_the_npm_test_placeholder
run_test 'init ts rejects root package-manager conflicts for child targets' test_init_ts_rejects_root_package_manager_conflict_for_child
run_test 'init ts rejects extra target arguments before side effects' test_init_ts_rejects_extra_path_arguments_before_side_effects
run_test 'init ts preserves custom test scripts' test_init_ts_preserves_custom_test_script
run_test 'init ts rejects targets outside the workspace root' test_init_ts_rejects_targets_outside_workspace_root

printf 'Passed %d language-tools tests.\n' "$PASS_COUNT"

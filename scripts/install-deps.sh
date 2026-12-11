#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/.." && pwd)
common_install_helpers="$repo_root/scripts/install/common.sh"

if [[ ! -f "$common_install_helpers" ]]; then
    printf 'error: missing shared installer helpers: %s\n' "$common_install_helpers" >&2
    exit 1
fi

# shellcheck source=scripts/install/common.sh
source "$common_install_helpers"

dependency_names=(
    ripgrep
    rtk
    trunk
    cargo-llvm-cov
    cargo-make
)

optional_dependency_names=(
    trunk
    cargo-llvm-cov
    cargo-make
)

print_supported_dependencies() {
    local dependency

    for dependency in "${dependency_names[@]}"; do
        printf '%s\n' "$dependency"
    done
}

contains_dependency() {
    local needle=$1
    shift

    local item
    for item in "$@"; do
        if [[ "$item" == "$needle" ]]; then
            return 0
        fi
    done

    return 1
}

append_dependency() {
    local dependency=$1

    if ! contains_dependency "$dependency" "${dependency_names[@]}"; then
        printf 'error: unsupported dependency: %s\n' "$dependency" >&2
        printf 'supported dependencies:\n' >&2
        print_supported_dependencies >&2
        exit 1
    fi

    if ! contains_dependency "$dependency" "${selected_dependencies[@]}"; then
        selected_dependencies+=("$dependency")
    fi
}

append_csv_dependencies() {
    local csv=$1
    local item

    IFS=',' read -r -a csv_dependencies <<< "$csv"
    for item in "${csv_dependencies[@]}"; do
        item=${item//[[:space:]]/}
        [[ -n "$item" ]] || continue
        append_dependency "$item"
    done
}

usage() {
    cat <<'EOF'
Usage: ./install-deps.sh [options] [dependency ...]

Install selected repository-wide developer dependencies.

Options:
  --dependency <name>      Install one dependency; repeatable.
  --dependencies <a,b,c>   Install a comma-separated list of dependencies.
  --all                    Install all supported dependencies.
  --list                   Print supported dependencies and exit.
  --dry-run                Print the install commands without running them.
  -h, --help               Show this help text.

Supported dependencies:
  ripgrep
  rtk
  trunk
  cargo-llvm-cov
    cargo-make

Failure policy:
    ripgrep and rtk are essential. trunk, cargo-llvm-cov, and cargo-make warn on failure.

Environment:
  INSTALL_DEPS             Comma-separated dependency list used when none are passed.

Examples:
  ./install-deps.sh
  ./install-deps.sh ripgrep rtk trunk
  ./install-deps.sh --dependency ripgrep
    ./install-deps.sh --dependencies "ripgrep,rtk,trunk,cargo-llvm-cov,cargo-make"
  ./install-deps.sh --dry-run
EOF
}

selected_dependencies=()
installed_dependencies=()
failed_dependencies=()
optional_failed_dependencies=()
dry_run=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dependency)
            [[ $# -ge 2 ]] || {
                printf 'error: --dependency requires a value\n' >&2
                exit 1
            }
            append_dependency "$2"
            shift 2
            ;;
        --dependencies)
            [[ $# -ge 2 ]] || {
                printf 'error: --dependencies requires a value\n' >&2
                exit 1
            }
            append_csv_dependencies "$2"
            shift 2
            ;;
        --all)
            selected_dependencies=()
            append_csv_dependencies "ripgrep,rtk,trunk,cargo-llvm-cov,cargo-make"
            shift
            ;;
        --list)
            print_supported_dependencies
            exit 0
            ;;
        --dry-run)
            dry_run=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --)
            shift
            while [[ $# -gt 0 ]]; do
                append_dependency "$1"
                shift
            done
            break
            ;;
        -*)
            printf 'error: unknown option: %s\n' "$1" >&2
            exit 1
            ;;
        *)
            append_dependency "$1"
            shift
            ;;
    esac
done

if [[ ${#selected_dependencies[@]} -eq 0 && -n "${INSTALL_DEPS:-}" ]]; then
    append_csv_dependencies "$INSTALL_DEPS"
fi

if [[ ${#selected_dependencies[@]} -eq 0 ]]; then
    append_csv_dependencies "ripgrep,rtk,trunk,cargo-llvm-cov,cargo-make"
fi

install_one() {
    local dependency=$1
    local command=()
    local post_command=()
    local failed=0

    case "$dependency" in
        ripgrep)
            command=(cargo install ripgrep --locked --quiet --force)
            ;;
        rtk)
            command=(cargo install --git https://github.com/rtk-ai/rtk --locked --quiet --force)
            ;;
        trunk)
            command=(cargo install trunk --locked --quiet --force)
            ;;
        cargo-llvm-cov)
            command=(cargo install cargo-llvm-cov --locked --quiet --force)
            post_command=(rustup component add llvm-tools-preview)
            ;;
        cargo-make)
            command=(cargo install cargo-make --locked --quiet --force)
            ;;
        *)
            printf 'error: unsupported dependency: %s\n' "$dependency" >&2
            return 1
            ;;
    esac

    printf '==> %s\n' "$dependency"
    printf '    %s\n' "${command[*]}"
    if [[ ${#post_command[@]} -gt 0 ]]; then
        printf '    %s\n' "${post_command[*]}"
    fi

    if [[ $dry_run -eq 1 ]]; then
        installed_dependencies+=("$dependency")
        return 0
    fi

    if ! (
        cd "$repo_root"
        run_filtered_command "$dependency" "${command[@]}"
    ); then
        failed=1
    fi

    if [[ $failed -eq 0 && ${#post_command[@]} -gt 0 ]]; then
        if ! (
            cd "$repo_root"
            run_filtered_command "$dependency (post)" "${post_command[@]}"
        ); then
            failed=1
        fi
    fi

    if [[ $failed -eq 0 ]]; then
        installed_dependencies+=("$dependency")
        return 0
    fi

    printf 'error: install failed for %s\n' "$dependency" >&2
    return 1
}

for dependency in "${selected_dependencies[@]}"; do
    if ! install_one "$dependency"; then
        if contains_dependency "$dependency" "${optional_dependency_names[@]}"; then
            optional_failed_dependencies+=("$dependency")
        else
            failed_dependencies+=("$dependency")
        fi
    fi
done

if [[ ${#optional_failed_dependencies[@]} -gt 0 ]]; then
    printf 'warning: optional dependencies unavailable: '
    print_joined_items "${optional_failed_dependencies[@]}"
    printf '\n'
fi

if ! installer_print_summary "${#selected_dependencies[@]}" installed_dependencies failed_dependencies "./install-deps.sh" "./install-deps.sh --help"; then
    exit 1
fi

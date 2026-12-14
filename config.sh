#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly NVIM_SOURCE="$SCRIPT_DIR/.config/nvim"
readonly EDITOR_SOURCE="$SCRIPT_DIR/.bashrc.d/set_editor.sh"
readonly DESKTOP_SOURCE="$SCRIPT_DIR/.local/share/applications/org.neovim.nvim.desktop"

readonly NVIM_TARGET="$HOME/.config/nvim"
readonly EDITOR_TARGET="$HOME/.bashrc.d/set_editor.sh"
readonly DESKTOP_TARGET="$HOME/.local/share/applications/org.neovim.nvim.desktop"

usage() {
	cat <<-'EOF'
		Usage: ./config.sh <deploy|remove>

		  deploy  Check Neovim and symlink this configuration into $HOME.
		  remove  Remove only the symlinks created by this script.
	EOF
}

check_neovim() {
	if ! command -v nvim >/dev/null 2>&1; then
		printf 'Error: Neovim is not installed (nvim was not found in PATH).\n' >&2
		return 1
	fi

	local version_output version major minor
	version_output="$(nvim --version 2>/dev/null)" || {
		printf 'Error: Unable to determine the installed Neovim version.\n' >&2
		return 1
	}
	version="${version_output%%$'\n'*}"

	if [[ ! "$version" =~ ^NVIM[[:space:]]+v([0-9]+)\.([0-9]+)\.[0-9]+ ]]; then
		printf 'Error: Unable to parse Neovim version from: %s\n' "$version" >&2
		return 1
	fi

	major="${BASH_REMATCH[1]}"
	minor="${BASH_REMATCH[2]}"

	if ((major == 0 && minor < 13)); then
		printf 'Error: Neovim >= 0.13.0 is required; found %s.\n' "$version" >&2
		return 1
	fi

	printf 'Found %s.\n' "$version"
}

check_source() {
	if [[ "$1" != "$NVIM_SOURCE" && ! -f "$1" ]]; then
		printf 'Error: Required file is missing: %s\n' "$1" >&2
		return 1
	elif [[ "$1" == "$NVIM_SOURCE" && ! -d "$1" ]]; then
		printf 'Error: Required directory is missing: %s\n' "$1" >&2
		return 1
	fi
}

check_target() {
	local source="$1"
	local target="$2"

	if [[ -L "$target" ]]; then
		if [[ "$(readlink "$target")" == "$source" ]]; then
			return 0
		fi
		printf 'Error: %s is a symlink to another location.\n' "$target" >&2
		return 1
	fi

	if [[ -e "$target" ]]; then
		printf 'Error: %s already exists and is not managed by this script.\n' "$target" >&2
		return 1
	fi
}

link() {
	local source="$1"
	local target="$2"

	if [[ -L "$target" ]]; then
		printf 'Already linked: %s\n' "$target"
		return 0
	fi

	ln -s -- "$source" "$target"
	printf 'Linked: %s -> %s\n' "$target" "$source"
}

unlink() {
	local source="$1"
	local target="$2"

	if [[ -L "$target" && "$(readlink "$target")" == "$source" ]]; then
		rm -- "$target"
		printf 'Removed: %s\n' "$target"
	elif [[ -L "$target" || -e "$target" ]]; then
		printf 'Skipped (not managed by this script): %s\n' "$target"
	fi
}

deploy() {
	check_neovim

	local source target
	for source in "$NVIM_SOURCE" "$EDITOR_SOURCE" "$DESKTOP_SOURCE"; do
		check_source "$source"
	done

	# Check every destination before changing anything, and never overwrite
	# existing configuration that is not already managed by this script.
	for target in "$NVIM_TARGET" "$EDITOR_TARGET" "$DESKTOP_TARGET"; do
		case "$target" in
		"$NVIM_TARGET") source="$NVIM_SOURCE" ;;
		"$EDITOR_TARGET") source="$EDITOR_SOURCE" ;;
		"$DESKTOP_TARGET") source="$DESKTOP_SOURCE" ;;
		esac
		check_target "$source" "$target"
	done

	mkdir -p -- \
		"$HOME/.config" \
		"$HOME/.bashrc.d" \
		"$HOME/.local/share/applications"

	link "$NVIM_SOURCE" "$NVIM_TARGET"
	link "$EDITOR_SOURCE" "$EDITOR_TARGET"
	link "$DESKTOP_SOURCE" "$DESKTOP_TARGET"
}

remove() {
	unlink "$NVIM_SOURCE" "$NVIM_TARGET"
	unlink "$EDITOR_SOURCE" "$EDITOR_TARGET"
	unlink "$DESKTOP_SOURCE" "$DESKTOP_TARGET"
}

case "${1:-}" in
deploy)
	deploy
	;;
remove)
	remove
	;;
-h | --help | help)
	usage
	;;
*)
	usage >&2
	exit 1
	;;
esac

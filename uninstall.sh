#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Remove the files installed by install.sh.
#
#   ./uninstall.sh                  # current user
#   sudo ./uninstall.sh --system    # system-wide
#
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: uninstall.sh [--system]

  --system   remove the system-wide installation (needs root)
  -h, --help show this help
EOF
}

system=0
while (( $# )); do
    case "$1" in
        --system)  system=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

if (( system )); then
    bash_dir=/usr/local/share/bash-completion/completions
    zsh_dir=/usr/local/share/zsh/site-functions
    fish_dir=/usr/share/fish/vendor_completions.d
    priv=(sudo)
else
    bash_dir="${BASH_COMPLETION_USER_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion}/completions"
    zsh_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/site-functions"
    fish_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fish/completions"
    priv=()
fi

remove() {
    local f="$1"
    if [[ -e $f ]]; then
        "${priv[@]}" rm -f "$f"
        echo "removed $f"
    fi
}

remove "$bash_dir/wg-quick"
remove "$bash_dir/awg-quick"
remove "$bash_dir/quick-completion.bash"
remove "$zsh_dir/_wg-quick"
remove "$zsh_dir/_awg-quick"
remove "$fish_dir/wg-quick.fish"
remove "$fish_dir/awg-quick.fish"
remove "$fish_dir/_wqc-helpers.fish"

echo "Done. Start a new shell."

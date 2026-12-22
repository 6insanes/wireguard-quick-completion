#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Install Tab completion for wg-quick(8) and awg-quick(8) into the completion
# directories of the shells present on this machine.
#
#   ./install.sh                  # current user, every detected shell
#   ./install.sh --shell fish     # only fish (repeatable)
#   sudo ./install.sh --system    # system-wide, /usr/local + vendor dirs
#
set -euo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

usage() {
    cat <<'EOF'
Usage: install.sh [--system] [--shell bash|zsh|fish ...]

  --system   install for every user (writes to /usr/share, /usr/local/share,
             /usr/share/fish; needs root)
  --shell    install for this shell only, repeatable
  -h, --help show this help
EOF
}

system=0
requested=()
# Validate every requested shell before installing any files.
request_shell() {
    case "$1" in
        bash|zsh|fish) requested+=("$1") ;;
        '') echo "--shell needs a value" >&2; exit 2 ;;
        *) echo "unsupported shell: $1" >&2; exit 2 ;;
    esac
}

while (( $# )); do
    case "$1" in
        --system)  system=1; shift ;;
        --shell)   request_shell "${2-}"; shift 2 ;;
        --shell=*) request_shell "${1#*=}"; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

shells=()
if (( ${#requested[@]} )); then
    shells=("${requested[@]}")
else
    command -v bash >/dev/null 2>&1 && shells+=(bash)
    command -v zsh  >/dev/null 2>&1 && shells+=(zsh)
    command -v fish >/dev/null 2>&1 && shells+=(fish)
fi
(( ${#shells[@]} )) || { echo "no supported shell found" >&2; exit 1; }

if (( system )); then
    # /usr/local/share comes before /usr/share in bash-completion's search
    # path, so these win over the packaged completions without touching
    # distribution-owned files.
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

install_files() {
    local dir="$1"; shift
    "${priv[@]}" install -d -m 755 "$dir"
    local f
    for f in "$@"; do
        "${priv[@]}" install -m 644 "$f" "$dir/"
        echo "installed $(basename "$f") -> $dir"
    done
}

for shell in "${shells[@]}"; do
    case "$shell" in
        bash)
            install_files "$bash_dir" \
                "$here/completions/bash/wg-quick" \
                "$here/completions/bash/awg-quick" \
                "$here/completions/bash/quick-completion.bash"
            ;;
        zsh)
            install_files "$zsh_dir" \
                "$here/completions/zsh/_wg-quick" \
                "$here/completions/zsh/_awg-quick"
            ;;
        fish)
            install_files "$fish_dir" \
                "$here/completions/fish/wg-quick.fish" \
                "$here/completions/fish/awg-quick.fish" \
                "$here/completions/fish/_wqc-helpers.fish"
            ;;
    esac
done

cat <<EOF

Done. Reload your shell to pick it up:
  bash: exec bash        (or open a new terminal)
  zsh:  exec zsh
  fish:  exec fish
EOF

if [[ " ${shells[*]} " == *" zsh "* ]] && (( ! system )); then
    cat <<EOF
  zsh: if the directory is not on your \$fpath yet, add this to ~/.zshrc:
          fpath=($zsh_dir \$fpath)
EOF
fi

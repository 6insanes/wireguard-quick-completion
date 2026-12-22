#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Smoke test: feeds a throw-away config directory to every supported shell and
# checks what Tab would offer. Needs bash, zsh and fish installed.
#
set -uo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/wg" "$tmp/awg"
: > "$tmp/wg/alpha.conf"
: > "$tmp/wg/beta.conf"
: > "$tmp/awg/gamma.conf"

export WQC_WG_DIR="$tmp/wg"
export WQC_AWG_DIR="$tmp/awg"
export WQC_NO_SUDO=1

fail=0
check() {
    local label="$1" expected="$2" actual="$3"
    if [[ "$expected" == "$actual" ]]; then
        printf 'ok    %s -> [%s]\n' "$label" "$actual"
    else
        printf 'FAIL  %s -> [%s], expected [%s]\n' "$label" "$actual" "$expected"
        fail=1
    fi
}

words_of() {
    # One candidate per line: a single candidate that happens to contain spaces
    # must stay visible as one line instead of being split into fake matches.
    sed '/^$/d' | sort | tr '\n' ' ' | sed 's/ $//'
}

# --- installer -------------------------------------------------------------
# A typo in a later --shell must not leave the first shell installed.
install_test() {
    HOME="$tmp/home" XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" \
        BASH_COMPLETION_USER_DIR="$tmp/bash" bash "$here/install.sh" "$@" >/dev/null 2>&1
}
install_test --shell bash --shell=fsh
check "install: unsupported shell" 2 "$?"
[[ ! -e $tmp/bash ]]
check "install: no partial installation" 0 "$?"
install_test --shell
check "install: missing shell" 2 "$?"
install_test --shell=
check "install: empty shell" 2 "$?"
install_test --shell bash --shell=fish
check "install: multiple shells" 0 "$?"
[[ -f $tmp/bash/completions/wg-quick && -f $tmp/config/fish/completions/wg-quick.fish ]]
check "install: both shells installed" 0 "$?"

# --- bash ------------------------------------------------------------------
# The last argument is the word under the cursor: pass "" to emulate a trailing
# space, or a partial word such as "u" to emulate `wg-quick u<Tab>`.
bash_complete() {
    COMP_WORDS=("$@")
    COMP_CWORD=$(( $# - 1 ))
    COMPREPLY=()
    # shellcheck source=/dev/null
    source "$here/completions/bash/quick-completion.bash"
    _wqc_main "${COMP_WORDS[0]##*/}"
    printf '%s\n' "${COMPREPLY[@]}"
}

if command -v bash >/dev/null 2>&1; then
    check "bash: wg-quick <Tab>" "down save strip up" \
        "$(bash_complete wg-quick "" | words_of)"
    check "bash: wg-quick u<Tab>" "up" \
        "$(bash_complete wg-quick u | words_of)"
    check "bash: wg-quick up <Tab>" "alpha beta" \
        "$(bash_complete wg-quick up "" | words_of)"
    check "bash: awg-quick up <Tab>" "gamma" \
        "$(bash_complete awg-quick up "" | words_of)"
    check "bash: sudo wg-quick up <Tab>" "alpha beta" \
        "$(bash_complete sudo wg-quick up "" | words_of)"
fi

# --- fish ------------------------------------------------------------------
# Fish picks the first completion file named after the command, and the user
# directory wins over the one shipped by the fish package, so our files fully
# replace the built-in wg-quick completion.
if command -v fish >/dev/null 2>&1; then
    mkdir -p "$tmp/fishcfg/fish/completions"
    cp "$here"/completions/fish/*.fish "$tmp/fishcfg/fish/completions/"
    fish_complete() {
        XDG_CONFIG_HOME="$tmp/fishcfg" fish -c "complete -C'$1'" 2>/dev/null | cut -f1
    }
    check "fish: wg-quick <Tab>" "down save strip up" \
        "$(fish_complete 'wg-quick ' | words_of)"
    check "fish: wg-quick up <Tab>" "alpha beta" \
        "$(fish_complete 'wg-quick up ' | words_of)"
    check "fish: awg-quick up <Tab>" "gamma" \
        "$(fish_complete 'awg-quick up ' | words_of)"
fi

# --- zsh -------------------------------------------------------------------
if command -v zsh >/dev/null 2>&1; then
    zsh_complete() {
        local cmd="$1" sub="$2"
        zsh -f -c '
            fpath=("'"$here"'/completions/zsh" $fpath)
            autoload -Uz compinit && compinit -u -D
            compadd() {
                while (( $# )); do
                    case $1 in
                        -*) shift ;;
                        *) print -r -- "$1"; shift ;;
                    esac
                done
            }
            words=("'"$cmd"'" "'"$sub"'" "")
            CURRENT=3
            _'"$cmd"' 2>/dev/null
        ' 2>/dev/null
    }
    check "zsh: wg-quick up <Tab>" "alpha beta" \
        "$(zsh_complete wg-quick up | words_of)"
    check "zsh: awg-quick up <Tab>" "gamma" \
        "$(zsh_complete awg-quick up | words_of)"
fi

if (( fail )); then
    echo "smoke test failed" >&2
    exit 1
fi
echo "all good"

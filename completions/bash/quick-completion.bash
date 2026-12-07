# SPDX-License-Identifier: MIT
#
# Tab completion for wg-quick(8) and awg-quick(8).
#
# Loaded by bash-completion through the two thin loaders in this directory
# (completions/wg-quick and completions/awg-quick), so nothing is sourced
# until you press Tab for the first time.

# Config directory each tool actually reads. wg-quick keeps interfaces in
# /etc/wireguard, AmneziaWG's copy of it in /etc/amnezia/amneziawg.
_wqc_conf_dir() {
    case "${1##*/}" in
        awg-quick) printf '%s\n' "${WQC_AWG_DIR:-/etc/amnezia/amneziawg}" ;;
        *)         printf '%s\n' "${WQC_WG_DIR:-/etc/wireguard}" ;;
    esac
}

# Interface names from the config directory. Both directories are mode 700
# root by default, where a plain user cannot list anything; fall back to
# `sudo -n`, which never prompts and simply yields nothing when no cached
# ticket or NOPASSWD rule exists. Set WQC_NO_SUDO=1 to skip that entirely.
_wqc_conf_names() {
    local dir out name
    dir="$(_wqc_conf_dir "$1")"
    if [[ -r $dir && -x $dir ]]; then
        out="$(command ls -1 -- "$dir" 2>/dev/null)"
    elif [[ ${WQC_NO_SUDO:-0} != 1 ]]; then
        out="$(sudo -n ls -1 -- "$dir" 2>/dev/null || true)"
    fi
    while IFS= read -r name; do
        [[ $name == *.conf ]] && printf '%s\n' "${name%.conf}"
    done <<< "${out:-}"
}

# Interfaces that are actually up, straight from the tool itself.
_wqc_active_names() {
    local tool=wg
    [[ ${1##*/} == awg-quick ]] && tool=awg
    command -v "$tool" >/dev/null 2>&1 || return 0
    "$tool" show interfaces 2>/dev/null || true
}

_wqc_reply() {
    local names="$1" cur="$2"
    # Interface names never contain whitespace, so the default IFS is right:
    # compgen -W splits its word list on IFS, and a newline-only IFS would turn
    # "up down save strip" into a single candidate.
    # shellcheck disable=SC2207 # word splitting on whitespace is intended
    COMPREPLY=( $(compgen -W "$names" -- "$cur") )
}

_wqc_reply_path() {
    local cur="$1"
    local -a files dirs
    mapfile -t files < <(compgen -f -X '!*.conf' -- "$cur")
    mapfile -t dirs < <(compgen -d -- "$cur")
    COMPREPLY=( "${files[@]}" "${dirs[@]}" )
}

_wqc_main() {
    local cmd="${1##*/}" cur="${COMP_WORDS[COMP_CWORD]}"
    local i idx=-1 argi sub

    # Skip a leading `sudo`, `doas`, `env VAR=1`, ... and find the tool itself.
    for ((i = 0; i <= COMP_CWORD; i++)); do
        case "${COMP_WORDS[i]##*/}" in
            wg-quick | awg-quick) idx=$i; break ;;
        esac
    done
    (( idx >= 0 )) || return 0

    COMPREPLY=()
    argi=$(( COMP_CWORD - idx - 1 ))

    # `wg-quick <Tab>`
    if (( argi <= 0 )); then
        _wqc_reply "up down save strip" "$cur"
        return 0
    fi

    # Nothing meaningful after `wg-quick up iface <Tab>`.
    (( argi > 1 )) && return 0

    sub="${COMP_WORDS[idx + 1]}"
    case "$sub" in
        up)
            if [[ $cur == /* || $cur == ./* || $cur == ../* ]]; then
                _wqc_reply_path "$cur"
            else
                _wqc_reply "$(_wqc_conf_names "$cmd")" "$cur"
            fi
            ;;
        down | save)
            _wqc_reply "$(_wqc_active_names "$cmd")" "$cur"
            ;;
        strip)
            if [[ $cur == /* || $cur == ./* || $cur == ../* ]]; then
                _wqc_reply_path "$cur"
            else
                _wqc_reply "$(_wqc_conf_names "$cmd")" "$cur"
            fi
            ;;
    esac
    return 0
}

complete -o filenames -F _wqc_main wg-quick awg-quick

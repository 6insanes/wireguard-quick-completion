# SPDX-License-Identifier: MIT
#
# Helpers shared by the wg-quick.fish and awg-quick.fish completions. This file
# is sourced from them and is never loaded on its own (fish only loads files
# named after a command).
#
# Interface names come from the config directory for `up`/`strip` and from the
# tool itself for `down`/`save`. Those config directories are mode 700 root by
# default, so a plain user cannot list them; `sudo -n` is tried next, which
# never prompts and just yields nothing without a cached ticket or a NOPASSWD
# rule. WQC_NO_SUDO=1 disables that attempt.

function __wqc_conf_dir --argument-names cmd
    switch $cmd
        case awg-quick
            if set -q WQC_AWG_DIR; and test -n "$WQC_AWG_DIR"
                echo $WQC_AWG_DIR
            else
                echo /etc/amnezia/amneziawg
            end
        case '*'
            if set -q WQC_WG_DIR; and test -n "$WQC_WG_DIR"
                echo $WQC_WG_DIR
            else
                echo /etc/wireguard
            end
    end
end

function __wqc_conf_names --argument-names cmd
    set -l dir (__wqc_conf_dir $cmd)
    set -l out
    if test -r "$dir" -a -x "$dir"
        set out (command ls -1 -- $dir 2>/dev/null)
    else if test "$WQC_NO_SUDO" != 1
        set out (sudo -n ls -1 -- $dir 2>/dev/null)
    end
    for name in $out
        if string match -q '*.conf' -- $name
            string replace -r '\.conf$' '' -- $name
        end
    end
end

function __wqc_active_names --argument-names cmd
    set -l tool wg
    test "$cmd" = awg-quick; and set tool awg
    command -q $tool; or return
    $tool show interfaces 2>/dev/null
end

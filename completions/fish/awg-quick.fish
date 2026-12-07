# SPDX-License-Identifier: MIT
#
# Tab completion for awg-quick(8), the AmneziaWG variant of wg-quick. Helpers
# live in _wqc-helpers.fish next to this file.

source (status dirname)/_wqc-helpers.fish

complete -c awg-quick -f
complete -c awg-quick -n '__fish_use_subcommand' -a up -d 'Create the interface from its config'
complete -c awg-quick -n '__fish_use_subcommand' -a down -d 'Tear the interface down'
complete -c awg-quick -n '__fish_use_subcommand' -a save -d 'Save the running config back to the file'
complete -c awg-quick -n '__fish_use_subcommand' -a strip -d 'Print the config without awg-quick-only keys'
complete -c awg-quick -n '__fish_seen_subcommand_from up strip' -a '(__wqc_conf_names awg-quick)' -d interface
complete -c awg-quick -n '__fish_seen_subcommand_from down save' -a '(__wqc_active_names awg-quick)' -d 'active interface'

# SPDX-License-Identifier: MIT
#
# Tab completion for wg-quick(8). Helpers live in _wqc-helpers.fish next to
# this file.

source (status dirname)/_wqc-helpers.fish

complete -c wg-quick -f
complete -c wg-quick -n '__fish_use_subcommand' -a up -d 'Create the interface from its config'
complete -c wg-quick -n '__fish_use_subcommand' -a down -d 'Tear the interface down'
complete -c wg-quick -n '__fish_use_subcommand' -a save -d 'Save the running config back to the file'
complete -c wg-quick -n '__fish_use_subcommand' -a strip -d 'Print the config without wg-quick-only keys'
complete -c wg-quick -n '__fish_seen_subcommand_from up strip' -a '(__wqc_conf_names wg-quick)' -d interface
complete -c wg-quick -n '__fish_seen_subcommand_from down save' -a '(__wqc_active_names wg-quick)' -d 'active interface'

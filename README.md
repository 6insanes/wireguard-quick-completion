# wireguard-quick-completion

Tab completion for **`wg-quick`** and **`awg-quick`** (WireGuard and
AmneziaWG) in **bash**, **zsh** and **fish**.

```console
$ wg-quick up <TAB>
4px  ichunihin  vova

$ awg-quick up <TAB>
almata  almata-newip

$ sudo wg-quick down <TAB>
4px  ichunihin-wg
```

## Why another completion?

Because the ones shipped with `wireguard-tools`, `amneziawg-tools` and fish
leave you typing interface names by hand:

1. **`/etc/wireguard` and `/etc/amnezia/amneziawg` are mode `700 root`.** A
   normal user cannot list them, so the packaged bash completions silently
   fall back to the current directory:

   ```console
   $ wg-quick up <TAB>
   .git  Makefile  src  ...        # not a single interface name
   ```

2. **`awg-quick` completion is a copy of the WireGuard one.** It looks for
   configs in `/etc/wireguard` instead of AmneziaWG's own directory, and asks
   `wg show interfaces` instead of `awg show interfaces`, so it offers the
   wrong names for the wrong tool.

3. **zsh has nothing, fish completes the wrong thing.** fish's built-in
   completion offers *running* interfaces for every subcommand — yet `up`
   needs a **config file**, and an interface that is already running is the
   one case `up` cannot use.

This project fixes all three: it reads the real config directory, falls back
to a non-interactive `sudo -n` when that directory is root-only, and offers
different candidates for `up`/`strip` (config files) and `down`/`save`
(interfaces that are actually up).

## Features

- `up` / `strip` are completed with **interface names from the config
  directory**, `down` / `save` with the **interfaces that are currently up**.
- Works on root-only config directories — no password prompt ever, thanks to
  `sudo -n` (see below).
- Tab completion also works behind `sudo`, `doas` or `env VAR=1`:
  `sudo wg-quick up <TAB>` completes just like the bare command.
- Accepts config **paths** too: `wg-quick up ./my-tunnel<TAB>`.
- bash stays fast: the script is loaded lazily by `bash-completion`, only when
  you press <kbd>Tab</kbd> for the first time.
- Zero dependencies beyond the shell itself.

## Install

```console
$ git clone https://github.com/6insanes/wireguard-quick-completion.git
$ cd wireguard-quick-completion
$ ./install.sh
```

The installer detects the shells present on the machine and writes to the
user-level completion directories:

| Shell | Directory |
| --- | --- |
| bash | `${BASH_COMPLETION_USER_DIR:-~/.local/share/bash-completion}/completions` |
| zsh  | `~/.local/share/zsh/site-functions` |
| fish | `~/.config/fish/completions` |

Then reload the shell (`exec bash`, `exec zsh`, `exec fish`) or open a new
terminal.

Options:

```console
$ ./install.sh --shell fish          # only one shell, repeatable
$ sudo ./install.sh --system         # for every user (/usr/share, /usr/local/share)
$ ./uninstall.sh                     # remove the user-level installation
```

For zsh the completion directory must be on `$fpath`; the installer prints the
one line to add to `~/.zshrc` if needed:

```zsh
fpath=(~/.local/share/zsh/site-functions $fpath)
```

## Root-only config directories

Both `/etc/wireguard` and `/etc/amnezia/amneziawg` are `700 root` by default,
which is why completion normally cannot see the config files. This project
never prompts for a password: it calls `sudo -n`, so it only succeeds when
sudo can run without asking. You have two ways to allow it:

```console
# 1. Let the user list the directory (keys stay 600 root)
$ sudo chmod 755 /etc/wireguard /etc/amnezia/amneziawg
```

```console
# 2. Or grant a passwordless listing only — /etc/sudoers.d/wg-completion
igor ALL=(root) NOPASSWD: /usr/bin/ls -1 -- /etc/wireguard, /usr/bin/ls -1 -- /etc/amnezia/amneziawg
```

If neither is set up, everything still works for `down`/`save` (interfaces
come from `wg show interfaces` / `awg show interfaces`), while `up`/`strip`
have nothing to offer. Set `WQC_NO_SUDO=1` to skip the `sudo -n` attempt
entirely.

## Configuration

| Variable | Default | Meaning |
| --- | --- | --- |
| `WQC_WG_DIR` | `/etc/wireguard` | where `wg-quick` configs live |
| `WQC_AWG_DIR` | `/etc/amnezia/amneziawg` | where `awg-quick` configs live |
| `WQC_NO_SUDO` | unset | `1` disables the `sudo -n` fallback |

The two directory variables are mainly for tests and for wrappers that keep
configs in a non-standard place.

## What gets completed

| Command | Candidates |
| --- | --- |
| `wg-quick <Tab>` | `up`, `down`, `save`, `strip` |
| `wg-quick up <Tab>` | interface names from `/etc/wireguard/*.conf` (or a path) |
| `wg-quick strip <Tab>` | same as `up` |
| `wg-quick down <Tab>` | interfaces currently up, from `wg show interfaces` |
| `wg-quick save <Tab>` | same as `down` |
| `awg-quick ...` | identical, using `/etc/amnezia/amneziawg` and `awg show interfaces` |

## Compatibility

Written against the shells and tools available on Ubuntu 24.04:

- bash 4.4+ with `bash-completion` (the package is present on virtually every
  distribution);
- zsh 5.4+ (`compinit`);
- fish 3.4+ (`status dirname`);
- `wireguard-tools` (`wg-quick`) and/or `amneziawg-tools` (`awg-quick`).

The scripts only use POSIX-ish shell features and standard tools (`ls`,
`sudo`), so other distributions should work too.

## Tests

```console
$ ./tests/smoke.sh
ok    bash: wg-quick <Tab> -> [down save strip up]
ok    bash: wg-quick up <Tab> -> [alpha beta]
...
```

The smoke test feeds a throw-away config directory to each shell and checks
the candidates that <kbd>Tab</kbd> would produce. It needs bash, zsh and fish
installed and touches nothing outside a temporary directory.

## Layout

```
completions/bash/quick-completion.bash   shared implementation
completions/bash/wg-quick                bash-completion loader
completions/bash/awg-quick               bash-completion loader
completions/zsh/_wg-quick                zsh completion
completions/zsh/_awg-quick               zsh completion
completions/fish/wg-quick.fish           fish completion
completions/fish/awg-quick.fish          fish completion
completions/fish/_wqc-helpers.fish       helpers sourced by both fish files
install.sh                               user-level / system-wide installer
uninstall.sh                             removes the installed files
tests/smoke.sh                           cross-shell smoke test
```

## License

MIT — see [LICENSE](LICENSE).

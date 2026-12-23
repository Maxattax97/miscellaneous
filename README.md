# `dotfiles`

[![Build Status](https://github.com/Maxattax97/miscellaneous/actions/workflows/ci.yaml/badge.svg?branch=master)](https://github.com/Maxattax97/miscellaneous/actions/workflows/ci.yaml)

## Screenshots

![btop, ctop, tmux, man, neofetch](assets/btop.png)

![zathura, pcmanfm, qalculate](assets/zathura.png)

![neovim](assets/neovim.png)

![sxiv, rofi, dunst, chatgpt, st](assets/sxiv.png)

![weechat, newsboat](assets/weechat.png)

![rofi](assets/rofi.png)

## Installation

The GPG private key for identity
`9AC8DC8D17BA0401CBD0F4E16077844530A4A68E` must be available to unlock this
repository's git-crypt key. Unlock the clone before applying it so git-crypt
decrypts the private source files and re-encrypts future edits when committed.

Clone and unlock the repository, then run the installer from the clone:

```bash
git clone git@github.com:Maxattax97/miscellaneous.git
cd miscellaneous
git-crypt unlock
./install.sh
```

For an existing clone, run `git-crypt unlock` once before applying. The
bootstrap script uses that checkout as the `chezmoi` source and applies it:

```bash
./install.sh
```

### Nix

`install.sh` offers to install `nix/` as a Nix profile entry when `nix` is on the
PATH. It is opt-in: `AUTOMATED=1` runs skip it. `nix/packages.txt` lists every
tool and where it used to come from. When the profile also has a separate
toolchain flake (a profile entry whose flake URL ends in `dev-tools`), it
installs `#personal`, which leaves out the `base` tools that flake already
provides; otherwise `#all`. Rerunning the installer switches between the two
when that flake comes or goes.

The entry is added at priority 10, below Nix's default of 5, so a tool both
flakes ship resolves to the toolchain flake instead of failing the install.
When the flake is installed, the common- and workstation-utilities steps skip
the brew and distro packages it provides and install only what Nix lacks (gcc,
herdr, pinentry-mac, ruby, and similar).

`nix profile upgrade` re-reads `packages.txt` but keeps `nix/flake.lock`; to
move to newer nixpkgs, run `nix flake update` in `nix/` and commit the lock.

For a disposable NixOS bspwm desktop, see the
[workstation VM inventory, headed runbook, and automated smoke check](nix/workstation/README.md).

### `zsh`

Open a fresh shell and let the zsh plugins automatically install. You may have to restart your shell, sometimes it breaks.

### Git worktrees

The common utilities installer installs [wtp](https://github.com/satococoa/wtp) if it is missing. To install it separately, run `bash scripts/install-wtp.sh`. Open a new shell to enable navigation and completion. From a repository, use `wtp add -b feature/name`, `wtp list`, `wtp cd feature/name`, and `wtp cd @` to return to the main worktree. Existing worktrees remain available in `wtp list`; see the upstream documentation for removal and project-specific setup hooks.

```bash
zsh
```

### Post-quantum key exchange

Use current clients and keep their hybrid key exchange defaults. The managed
SSH configuration leaves algorithm selection to OpenSSH and the host's crypto
policy. OpenSSH 10 starts with a hybrid by default and retains classical options
for older peers. Check a trusted SSH alias with
`bash scripts/check-ssh-pq.sh <alias>`. The check runs `ssh -G`, so it evaluates
normal SSH configuration rules without opening an SSH session. It reports the
local preference. The negotiated result also depends on the server.

Current Firefox and Chromium-based browsers offer hybrid key agreement by
default. When troubleshooting an individual browser, check `about:policies`
or the browser's policy page (such as `chrome://policy`) for overrides.
Applications using OpenSSL 3.5 or later can also inherit its hybrid default.
Application and distribution policies can override those defaults. Use
`curl --version` to identify curl's TLS backend before applying OpenSSL guidance.
Keep the normal certificate checks and secure classical fallbacks in place.

### `tmux`

In tmux, you must install your plugins with the key combination `Ctrl-a I`.

### `nvim`

Open neovim to have it automatically install plugins. It will also automatically update every week.

```bash
nvim
```

## Upgrading an existing installation

Before applying, the migration copies the contents of symlinked managed
configuration directories into independent directories in your home. This
preserves local-only files such as WeeChat logs and state and leaves their old
directories intact. If pulling the update removed a directory from the checkout,
the migration replaces the dangling symlink and chezmoi installs the managed
files there. Later applies skip directories already migrated. Keep your normal
backups and review `chezmoi diff` before applying changes.

## Updating

If you initialized from the remote repo, update with:

```bash
chezmoi update
```

If you are working from a local clone, pull your changes and re-apply them:

```bash
git pull
chezmoi -S "$PWD" apply
```

## Overview

This repository contains configurations for:

- `bash`
- `bspwm`
- `btop`
- `chrony`
- `copyq`
- `dunst`
- `ghostty`
- `lcov`
- `mpd`
- `ncmpcpp`
- `neovim`
- `newsboat`
- `pacman`
- `pcmanfm`
- `picom`
- `polybar`
- `radare`
- `rofi`
- `sxhkd`
- `tmux`
- `variety`
- `weechat`
- `x11`
- `zathura`
- `zsh`

## `lcov`

![lcov](assets/lcov.png)

## Credits

Environment inspired by [Bresilla](https://github.com/bresilla/dotfiles/).

Check out my site at [maxocull.com](https://www.maxocull.com/)!

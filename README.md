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

### `zsh`

Open a fresh shell and let the zsh plugins automatically install. You may have to restart your shell, sometimes it breaks.

### Git worktrees

The common utilities installer installs [wtp](https://github.com/satococoa/wtp) if it is missing. To install it separately, run `bash scripts/install-wtp.sh`. Open a new shell to enable navigation and completion. From a repository, use `wtp add -b feature/name`, `wtp list`, `wtp cd feature/name`, and `wtp cd @` to return to the main worktree. Existing worktrees remain available in `wtp list`; see the upstream documentation for removal and project-specific setup hooks.

```bash
zsh
```

### `tmux`

In tmux, you must install your plugins with the key combination `Ctrl-a I`.

### `nvim`

Open neovim to have it automatically install plugins. It will also automatically update every week.

```bash
nvim
```

## Updating

All of my configurations are linked to your home. Performing a `git pull` within
this repository then automatically gives you the latest version of these
files. Execute `./install.sh` after a pull to get any new packages or other updates.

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

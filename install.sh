#!/usr/bin/env bash
set -euo pipefail

# TODO: Convert this script to shell so it can run on lighter systems.

MISC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" > /dev/null && pwd)"
AUTOMATED="${AUTOMATED:-}"

# Ask an interactive yes/no question.  Automation is deliberately fail-closed:
# optional installs must never block on stdin or run without explicit consent.
confirm() {
    local prompt="$1" default="${2:-n}"
    if [ -n "${AUTOMATED}" ]; then
        response="$default"
        [ "$response" = y ]
        return
    fi
    if ! read -r -p "$prompt" response; then
        response="$default"
    fi
    case "${response:-$default}" in
        [yY] | [yY][eE][sS])
            response='y'
            return 0
            ;;
        *)
            response='n'
            return 1
            ;;
    esac
}

# Install Homebrew formulae (or casks with a leading --cask).  --quiet hides the
# "already installed" warnings on re-runs, and one failing package is retried
# alone so it cannot abort the rest of the batch.
brew_install() {
    local kind="--formula" package failed=""
    if [ "${1:-}" = "--cask" ]; then
        kind="--cask"
        shift
    fi
    if brew install --quiet "$kind" "$@"; then
        return 0
    fi
    for package in "$@"; do
        brew install --quiet "$kind" "$package" || failed+=" $package"
    done
    if [ -n "$failed" ]; then
        echo "Homebrew could not install:${failed}; continuing" >&2
    fi
}

# uv tool puts executables here (uv's own lookup order); later checks such as
# `command -v headroom` need it on PATH during this run, not only in new shells.
PATH="${UV_TOOL_BIN_DIR:-${XDG_BIN_HOME:-${HOME}/.local/bin}}:${PATH}"

# Print a package's normalized name (lowercase, '-' for '_' and '.'), the form
# that both `uv tool list` and `pipx list --short` print.
normalized_package_name() {
    printf '%s' "$1" | tr '[:upper:]_.' '[:lower:]--'
}

# Whether uv already manages a tool.
uv_tool_installed() {
    uv tool list 2> /dev/null | grep "^$(normalized_package_name "$1") v" > /dev/null
}

# Uninstall the named packages from pipx, if pipx has them.  pipx removes only
# executables that link into its own venvs, so uv-owned ones survive.
pipx_uninstall() {
    local package name
    command -v pipx > /dev/null 2>&1 || return 0
    for package in "$@"; do
        name="$(normalized_package_name "$package")"
        if pipx list --short 2> /dev/null | grep "^${name} " > /dev/null; then
            echo "Removing ${package} from pipx"
            pipx uninstall "$name" > /dev/null || echo "pipx could not uninstall ${package}; continuing" >&2
        fi
    done
}

# Install a uv tool unless uv already manages it, then drop any pipx copy;
# failures continue and keep the pipx copy.  --force takes over executables another installer
# left in the shared bin directory.  Arguments after the package are passed to
# `uv tool install`.
uv_tool_install_missing() {
    local package="$1"
    shift
    if ! uv_tool_installed "$package"; then
        if uv tool install --force "$@" "$package"; then
            pipx_uninstall "$package"
        else
            echo "uv could not install ${package}; continuing" >&2
        fi
    fi
}

if [ -n "${AUTOMATED}" ]; then
    AUTOMATED_PACMAN_FLAGS="--noconfirm"
else
    # You have to fill it with something otherwise you get a target error.
    AUTOMATED_PACMAN_FLAGS="--confirm"
fi

echo "Linking from ${MISC_DIR} ..."

TEXT_RED='\033[0;91m'
TEXT_RESET='\033[0m'
TEXT_BLINK='\033[5m'

link_skipped_files=""
link_linked_files=""
link_already_linked_count=0

link_source() {
    src="${MISC_DIR}/${1}"
    dest="${HOME}/${3:-$1}"

    if [ -h "$dest" ]; then
        # Directory sources carry a trailing slash, so compare targets without it.
        link_target="$(readlink "$dest")"
        if [ "${link_target%/}" = "${src%/}" ]; then
            link_already_linked_count=$((link_already_linked_count + 1))
        else
            echo -e "${TEXT_RED}${TEXT_BLINK}Not overwriting unmanaged link $dest -> $link_target.${TEXT_RESET}"
            link_skipped_files+="$dest "
        fi
    elif [ -f "$dest" ]; then
        echo -e "${TEXT_RED}${TEXT_BLINK}Not overwriting unmanaged file $dest.${TEXT_RESET}"
        link_skipped_files+="$dest "
    elif [ -d "$dest" ]; then
        echo -e "${TEXT_RED}${TEXT_BLINK}Not overwriting unmanaged directory $dest.${TEXT_RESET}"
        link_skipped_files+="$dest "
    else
        #echo "Linking $src -> $dest ..."
        link_linked_files+="$dest "
        ln -sf "$src" "$dest"
    fi
}

setup_zsh() {
    if ! zsh_path="$(command -v zsh)"; then
        echo "zsh is not installed; skipping zsh setup"
        return
    fi

    if [ ! -d "${HOME}/.zplug" ]; then
        echo "Installing zplug ..."
        if type git > /dev/null 2>&1; then
            git clone "https://github.com/zplug/zplug" "${HOME}/.zplug"
        else
            echo "git is not installed; skipping zplug installation"
        fi
    fi

    if ! grep -qxF "$zsh_path" /etc/shells; then
        echo "Adding $zsh_path to /etc/shells"
        printf "%s\n" "$zsh_path" | sudo tee -a /etc/shells > /dev/null
    fi

    current_user="${USER:-$(id -un)}"
    current_shell="${SHELL:-}"
    if command -v getent > /dev/null 2>&1 \
        && passwd_entry="$(getent passwd "$current_user")"; then
        current_shell="${passwd_entry##*:}"
    elif command -v dscl > /dev/null 2>&1 \
        && dscl_entry="$(dscl . -read "/Users/${current_user}" UserShell 2> /dev/null)"; then
        # macOS keeps login shells in Directory Services, not /etc/passwd.
        current_shell="${dscl_entry##* }"
    fi

    if [[ ${current_shell##*/} != "zsh" ]]; then
        if [ -n "${AUTOMATED}" ]; then
            sudo chsh -s "$zsh_path" "$current_user"
        else
            chsh -s "$zsh_path" "$current_user"
        fi
        echo "Default shell changed to $zsh_path. Log out and back in for it to take effect."
    else
        echo "Default shell is already zsh"
    fi
}

# Dot files
link_source .ctags 1
link_source .bashrc 1
link_source .zshrc 1
link_source .tmux.conf 1
link_source .tmux.sh 1
link_source .tmuxline.conf 1
link_source .Xdefaults 1
link_source .Xdefaults 1 .Xresources
link_source .eslintrc.json 0
link_source ".gtkrc-2.0" 0
link_source .xinitrc 0
link_source .xprofile 0
link_source .warprc 0
link_source .lcovrc 1
link_source .lcovrc.gcov.css 1

# Dot directories
mkdir -p "${HOME}/.config/"

mkdir -p "${HOME}/.ncmpcpp"
link_source "config/ncmpcpp/config" 1 ".ncmpcpp/config"

mkdir -p "${HOME}/.gnupg"
link_source "config/gnupg/gpg.conf" 0 ".gnupg/gpg.conf"
if [[ "$(uname)" == "Darwin" ]]; then
    # macOS owns the reader through PC/SC; gpg's built-in CCID driver fights it.
    link_source "config/gnupg/scdaemon.conf" 0 ".gnupg/scdaemon.conf"
    # dirmngr's own resolver ignores macOS DNS settings; see the file.
    link_source "config/gnupg/dirmngr.conf" 0 ".gnupg/dirmngr.conf"
fi

mkdir -p "${HOME}/.ssh"
link_source "config/ssh/config" 0 ".ssh/config"
link_source "config/ssh/aws-ssm-ec2-proxy-command.sh" 1 ".ssh/aws-ssm-ec2-proxy-command.sh"

# Linked folders
link_source "config/SpaceVim.d" 1 ".SpaceVim.d"
link_source ".tmuxp" 1

# Configure secured password (not included in this repo) with:
# /secure passphrase a strong password here
# /secure set freenode_password yourFreenodePasswordHere
link_source "config/weechat/" 1 ".weechat"

if [ ! -d "${HOME}/.tmux/plugins/tpm" ]; then
    git clone "https://github.com/tmux-plugins/tpm" "${HOME}/.tmux/plugins/tpm"
fi

# ~/.config/
link_source "config/i3/" 1 ".config/i3"
link_source "config/mpd/" 1 ".config/mpd"
link_source "config/polybar/" 1 ".config/polybar"
link_source "config/psd/" 1 ".config/psd"
link_source "config/compton/" 1 ".config/compton"
link_source "config/awesome/" 1 ".config/awesome"
link_source "config/gtk-3.0/" 0 ".config/gtk-3.0"
link_source "config/ranger/" 1 ".config/ranger"
link_source "config/rofi/" 1 ".config/rofi"
link_source "config/nvim/" 1 ".config/nvim"
link_source "config/newsboat/" 1 ".config/newsboat"
link_source "config/zathura/" 1 ".config/zathura"
link_source "config/bspwm/" 1 ".config/bspwm"
link_source "config/sxhkd/" 1 ".config/sxhkd"
link_source "config/dunst/" 1 ".config/dunst"
link_source "config/fontconfig/" 0 ".config/fontconfig"
link_source "config/pcmanfm/" 1 ".config/pcmanfm"
link_source "config/xmrig.json" 1 ".config/xmrig.json"
link_source "config/redrum.ini" 1 ".config/redrum.ini"
link_source "config/btop/" 1 ".config/btop"
link_source "config/Kvantum/" 1 ".config/Kvantum"
if [[ "$(uname)" == "Darwin" ]]; then
    # Link files rather than the directory so the optional macos include,
    # which restores Ghostty's Cmd shortcuts, exists only on macOS.
    mkdir -p "${HOME}/.config/ghostty"
    link_source "config/ghostty/config" 1 ".config/ghostty/config"
    link_source "config/ghostty-macos/config" 1 ".config/ghostty/macos"
else
    link_source "config/ghostty/" 1 ".config/ghostty"
fi

mkdir -p "${HOME}/.config/herdr"
link_source "config/herdr/config.toml" 1 ".config/herdr/config.toml"

mkdir -p "${HOME}/.config/opencode"
link_source "config/opencode/opencode.json" 1 ".config/opencode/opencode.json"
link_source "config/opencode/AGENTS.md" 1 ".config/opencode/AGENTS.md"

mkdir -p "${HOME}/.config/opencode/agents"
link_source "config/opencode/agents/worker.md" 1 ".config/opencode/agents/worker.md"
link_source "config/opencode/agents/review.md" 1 ".config/opencode/agents/review.md"
link_source "config/opencode/agents/principal.md" 1 ".config/opencode/agents/principal.md"

mkdir -p "${HOME}/.codex"
link_source "config/codex/AGENTS.md" 1 ".codex/AGENTS.md"
link_source "config/codex/hooks.json" 1 ".codex/hooks.json"

mkdir -p "${HOME}/.codex/rules"
link_source "config/codex/rules/safety.rules" 1 ".codex/rules/safety.rules"

codex_config="${HOME}/.codex/config.toml"
if [ ! -e "$codex_config" ]; then
    cp "${MISC_DIR}/config/codex/config.toml" "$codex_config"
fi

# Codex stores machine-local project trust and generated state in this file, so
# update only the defaults managed by this repository.
codex_config_tmp="$(mktemp "${codex_config}.XXXXXX")"
awk '
    function root_defaults() {
        if (!model) print "model = \"gpt-6.1-terra\""
        if (!effort) print "model_reasoning_effort = \"medium\""
        if (!approvals) print "approvals_reviewer = \"auto_review\""
    }
    function agent_defaults() {
        if (!submodel) print "default_subagent_model = \"gpt-6-luna\""
        if (!subeffort) print "default_subagent_reasoning_effort = \"medium\""
    }
    function tui_defaults() {
        if (!statusline) print "status_line = [\"model-with-reasoning\", \"context-remaining\", \"current-dir\", \"five-hour-limit\", \"weekly-limit\", \"used-tokens\"]"
        if (!statuscolors) print "status_line_use_colors = true"
    }
    function freecad_mcp_defaults() {
        print ""
        print "[mcp_servers.freecad]"
        print "command = \"uvx\""
        print "args = [\"freecad-mcp\"]"
    }
    skip_statusline {
        if ($0 ~ /]/) skip_statusline = 0
        next
    }
    /^\[/ {
        if (!left_root) {
            root_defaults()
            left_root = 1
        }
        if (section == "agents") agent_defaults()
        if (section == "tui") tui_defaults()
        if ($0 ~ /^\[agents\][[:space:]]*$/) section = "agents"
        else if ($0 ~ /^\[tui\][[:space:]]*$/) section = "tui"
        else section = "other"
        if (section == "agents") agents = 1
        if (section == "tui") tui = 1
        if ($0 ~ /^\[mcp_servers\.freecad\][[:space:]]*$/) freecad_mcp = 1
        print
        next
    }
    section == "" && /^[[:space:]]*model[[:space:]]*=/ {
        print "model = \"gpt-6.1-terra\""
        model = 1
        next
    }
    section == "" && /^[[:space:]]*model_reasoning_effort[[:space:]]*=/ {
        print "model_reasoning_effort = \"medium\""
        effort = 1
        next
    }
    section == "" && /^[[:space:]]*approvals_reviewer[[:space:]]*=/ {
        print "approvals_reviewer = \"auto_review\""
        approvals = 1
        next
    }
    section == "agents" && /^[[:space:]]*default_subagent_model[[:space:]]*=/ {
        print "default_subagent_model = \"gpt-6-luna\""
        submodel = 1
        next
    }
    section == "agents" && /^[[:space:]]*default_subagent_reasoning_effort[[:space:]]*=/ {
        print "default_subagent_reasoning_effort = \"medium\""
        subeffort = 1
        next
    }
    section == "tui" && /^[[:space:]]*status_line[[:space:]]*=/ {
        print "status_line = [\"model-with-reasoning\", \"context-remaining\", \"current-dir\", \"five-hour-limit\", \"weekly-limit\", \"used-tokens\"]"
        statusline = 1
        if ($0 !~ /]/) skip_statusline = 1
        next
    }
    section == "tui" && /^[[:space:]]*status_line_use_colors[[:space:]]*=/ {
        print "status_line_use_colors = true"
        statuscolors = 1
        next
    }
    { print }
    END {
        if (!left_root) root_defaults()
        if (section == "agents") agent_defaults()
        if (section == "tui") tui_defaults()
        if (!agents) {
            print ""
            print "[agents]"
            agent_defaults()
        }
        if (!tui) {
            print ""
            print "[tui]"
            tui_defaults()
        }
        if (!freecad_mcp) freecad_mcp_defaults()
    }
' "$codex_config" > "$codex_config_tmp"
mv "$codex_config_tmp" "$codex_config"

mkdir -p "${HOME}/.local/share/applications/"
link_source "config/mimeapps.list" 1 ".config/mimeapps.list"
link_source "config/mimeapps.list" 1 ".local/share/applications/mimeapps.list"

mkdir -p "${HOME}/.config/variety"
link_source "config/variety/variety.conf" 1 ".config/variety/variety.conf"

mkdir -p "${HOME}/.config/copyq"
link_source "config/copyq/copyq-commands.ini" 1 ".config/copyq/copyq-commands.ini"
link_source "config/copyq/copyq.conf" 1 ".config/copyq/copyq.conf"
link_source "config/copyq/copyq-filter.ini" 1 ".config/copyq/copyq-filter.ini"
link_source "config/copyq/copyq_geometry.ini" 1 ".config/copyq/copyq_geometry.ini"
link_source "config/copyq/copyq_tabs.ini" 1 ".config/copyq/copyq_tabs.ini"

# We only want to copy the roles folder from sgpt; the .sgptrc file contains our OpenAI key
shell_gpt_roles="${HOME}/.config/shell_gpt/roles"
# sgpt writes default roles into this directory, so it must not resolve into the checkout.
if [ -h "$shell_gpt_roles" ] && [ "$shell_gpt_roles" -ef "${MISC_DIR}/config/shell_gpt/roles" ]; then
    rm "$shell_gpt_roles"
fi
mkdir -p "$shell_gpt_roles"
for role in "${MISC_DIR}"/config/shell_gpt/roles/*.json; do
    link_source "config/shell_gpt/roles/${role##*/}" 1 ".config/shell_gpt/roles/${role##*/}"
done

# We link for both the regular and current/legacy Flatpak versions of FreeCAD.
mkdir -p "${HOME}/.var/app/org.freecad.FreeCAD/config/FreeCAD"
link_source "config/FreeCAD/user.cfg" 1 ".var/app/org.freecad.FreeCAD/config/FreeCAD/user.cfg"
mkdir -p "${HOME}/.var/app/org.freecadweb.FreeCAD/config/FreeCAD"
link_source "config/FreeCAD/user.cfg" 1 ".var/app/org.freecadweb.FreeCAD/config/FreeCAD/user.cfg"
mkdir -p "${HOME}/.config/FreeCAD"
link_source "config/FreeCAD/user.cfg" 1 ".config/FreeCAD/user.cfg"

mkdir -p "${HOME}/.config/PrusaSlicer/"
link_source "config/PrusaSlicer/filament/" 1 ".config/PrusaSlicer/filament"
link_source "config/PrusaSlicer/printer/" 1 ".config/PrusaSlicer/printer"
link_source "config/PrusaSlicer/print/" 1 ".config/PrusaSlicer/print"
link_source "config/PrusaSlicer/physical_printer/" 1 ".config/PrusaSlicer/physical_printer"

# awcli
mkdir -p "${HOME}/.aws"
link_source "config/aws/config" 0 ".aws/config"

# Binaries / executables
mkdir -p "${HOME}/bin/"

link_source "bin/ctlpanel" 1
link_source "bin/gspeak" 1
link_source "bin/idle-mine" 1
link_source "bin/reload-kde" 1
link_source "bin/restart-kde" 1
link_source "bin/logout-kde" 1

echo "Already linked: ${link_already_linked_count} paths"
if [ -n "${link_linked_files}" ]; then
    echo "Linked files: ${link_linked_files}"
fi
if [ -n "${link_skipped_files}" ]; then
    echo "Skipped unmanaged files: ${link_skipped_files}"
fi

echo "Environment installation complete"

# uv tool puts executables here (uv's own lookup order); later checks such as
# `command -v headroom` need it on PATH during this run, not only in new shells.
PATH="${UV_TOOL_BIN_DIR:-${XDG_BIN_HOME:-${HOME}/.local/bin}}:${PATH}"

# Print one "name<TAB>originalUrl<TAB>attrPath<TAB>priority" line per Nix profile element.
# jq comes from the flake itself, so run it through Nix before it is installed.
nix_profile_elements() {
    local jq=(jq)
    if ! [[ -x "$(command -v jq)" ]]; then
        jq=(nix run nixpkgs#jq --)
    fi
    nix profile list --json \
        | "${jq[@]}" -r '.elements | to_entries[] | [.key, (.value.originalUrl // ""), (.value.attrPath // ""), (.value.priority // 5)] | @tsv'
}

# Nix: one profile entry per flake, so this repo never depends on a separate toolchain
# flake (detected by a flake URL ending in dev-tools). The entry gets a lower priority
# (higher number) than Nix's default 5, so any tool both flakes ship resolves to that
# flake instead of aborting.
NIX_PROFILE_PRIORITY=10
install_nix_packages() {
    local flake="path:${MISC_DIR}/nix" attr=all elements current="" name url attr_path priority
    elements="$(nix_profile_elements)" || elements=""
    if printf '%s\n' "$elements" | awk -F '\t' '$2 ~ /(^|[\/:])dev-tools(\.git)?([\/?#]|$)/ { found = 1 } END { exit !found }'; then
        attr=personal
    fi
    while IFS=$'\t' read -r name url attr_path priority; do
        if [ "$url" != "$flake" ] && [[ $url != "${flake}?"* ]]; then
            continue
        fi
        if [[ $attr_path == *".${attr}" ]] && [ "$priority" = "$NIX_PROFILE_PRIORITY" ]; then
            current="$name"
        else
            # #all contains #personal, so switching sets must drop the other entry first;
            # an entry at another priority is re-added so the toolchain flake still wins overlaps.
            nix profile remove "$name"
        fi
    done <<< "$elements"
    if [ -n "$current" ]; then
        nix profile upgrade "$current"
    else
        nix profile add --priority "$NIX_PROFILE_PRIORITY" "${flake}#${attr}" \
            || nix profile install --priority "$NIX_PROFILE_PRIORITY" "${flake}#${attr}"
    fi
    if [ -d "${HOME}/.nix-profile/bin" ]; then
        PATH="${HOME}/.nix-profile/bin:${PATH}"
    fi
    # Not in nixpkgs; uv keeps its own Python, so it survives brew and Nix upgrades.
    if [[ -x "$(command -v uv)" ]]; then
        uv tool install flake8-pyproject || echo "Unable to install flake8-pyproject; continuing"
    fi
}

# Optional, so automation never installs it (see confirm).
if [[ -x "$(command -v nix)" ]] && confirm "Would you like to install packages from the Nix flake (nix/)? [y/N] " n; then
    install_nix_packages
    NIX_PACKAGES=1
else
    echo "Skipping Nix packages"
fi

if [ -n "${AUTOMATED}" ]; then
    response='y'
else
    confirm "Would you like to attempt an install of common utilities? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        if ! command -v wtp > /dev/null 2>&1; then
            bash "${MISC_DIR}/scripts/install-wtp.sh" || echo "Unable to install wtp; continuing"
        fi
        # TODO: install brew if we detect its a Mac
        # /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        # TODO: Verify weechat plugins are installed (probably aren't).
        # Each list starts with what the Nix flakes lack; the tools nix/packages.txt
        # (or the toolchain flake) provides are added only when the Nix flake was not installed.
        if [[ -x "$(command -v dnf)" ]]; then
            # gem needs ruby-devel on Fedora.
            # Not sure if other distros offer python3-virtualenv
            packages=(
                cargo
                dnf-plugins-core
                gcc
                python3-neovim
                python3-pip
                ruby-devel
                rubygems
                util-linux-user
                xsel
            )
            if [ -z "${NIX_PACKAGES:-}" ]; then
                packages+=(
                    bat
                    btop
                    chezmoi
                    ctags
                    curl
                    fastfetch
                    gh
                    git
                    git-delta
                    git-crypt
                    git-lfs
                    gnupg2
                    keychain
                    make
                    neovim
                    newsboat
                    nodejs
                    nodejs-npm
                    uv
                    python3
                    python3-virtualenv
                    ripgrep
                    tmux
                    weechat
                    zsh
                )
            fi
            sudo dnf install -y "${packages[@]}"
        elif [[ -x "$(command -v brew)" ]]; then
            # macOS has outdated version of curl, make, binutils, gcc
            # macOS login needs pinentry-mac in order to complete gpg git commit signing
            packages=(
                gcc
                herdr
                xsel
            )
            if [ -z "${NIX_PACKAGES:-}" ]; then
                packages+=(
                    bat
                    binutils
                    btop
                    chezmoi
                    ctags
                    curl
                    fastfetch
                    findutils
                    gh
                    git
                    git-delta
                    git-crypt
                    git-lfs
                    gnupg
                    gsed
                    keychain
                    libtool
                    make
                    neovim
                    newsboat
                    node
                    uv
                    pkg-config
                    python
                    ripgrep
                    rtk
                    tmux
                    virtualenv
                    weechat
                    zsh
                )
            fi
            brew_install "${packages[@]}"

            if [ -z "${AUTOMATED}" ]; then
                brew_install \
                    pinentry-mac
            fi

        elif [[ -x "$(command -v emerge)" ]]; then
            # Possibly missing: npm, python3-neovim
            packages=(
                dev-lang/ruby
                dev-python/pip
                dev-ruby/rubygems
                sys-apps/util-linux
                sys-devel/gcc
                x11-misc/xsel
            )
            if [ -z "${NIX_PACKAGES:-}" ]; then
                packages+=(
                    app-crypt/gnupg
                    app-editors/neovim
                    app-misc/fastfetch
                    app-misc/tmux
                    app-shells/zsh
                    dev-build/make
                    dev-lang/python
                    dev-python/uv
                    dev-python/virtualenv
                    dev-util/ctags
                    dev-vcs/git
                    dev-util/git-delta
                    dev-vcs/git-crypt
                    dev-vcs/git-lfs
                    net-irc/weechat
                    net-libs/nodejs
                    net-misc/curl
                    net-misc/keychain
                    net-news/newsboat
                    sys-apps/bat
                    sys-apps/ripgrep
                    sys-process/btop
                )
            fi
            sudo emerge --noreplace "${packages[@]}"
        elif [[ -x "$(command -v apt-get)" ]]; then
            # git-delta is distributed as a release .deb, not through apt.
            packages=(
                gcc
                python3-pip
                python3-pynvim
                ruby-rubygems
                xsel
            )
            if [ -z "${NIX_PACKAGES:-}" ]; then
                packages+=(
                    bat
                    btop
                    curl
                    fastfetch
                    git
                    git-crypt
                    git-lfs
                    gpg
                    keychain
                    make
                    neovim
                    newsboat
                    nodejs
                    npm
                    python3
                    python3-virtualenv
                    ripgrep
                    tmux
                    universal-ctags
                    weechat
                    zsh
                )
            fi
            sudo apt-get update
            sudo apt-get install -y "${packages[@]}"
        elif [[ -x "$(command -v pacman)" ]]; then
            packages=(
                gcc
                python-pip
                python-pynvim
                rubygems
                xsel
            )
            if [ -z "${NIX_PACKAGES:-}" ]; then
                packages+=(
                    bat
                    btop
                    chezmoi
                    ctags
                    curl
                    git
                    git-delta
                    git-crypt
                    git-lfs
                    github-cli
                    gnupg
                    keychain
                    make
                    neovim
                    newsboat
                    nodejs
                    npm
                    python
                    uv
                    python-virtualenv
                    ripgrep
                    tmux
                    weechat
                    zsh
                )
            fi
            sudo pacman -Syu --needed "$AUTOMATED_PACMAN_FLAGS" "${packages[@]}"

            if [[ -x "$(command -v yay)" ]]; then
                packages=(aws-cli-v2)
                if [ -z "${NIX_PACKAGES:-}" ]; then
                    packages+=(fastfetch)
                fi
                yay -Syu "$AUTOMATED_PACMAN_FLAGS" "${packages[@]}" --needed
            fi
        elif [[ -x "$(command -v pkg)" ]]; then
            sudo pkg install \
                bat \
                btop \
                chezmoi \
                ctags \
                curl \
                fastfetch \
                gcc \
                gh \
                git \
                git-delta \
                git-crypt \
                git-lfs \
                gmake \
                gnupg \
                keychain \
                neovim \
                newsboat \
                node \
                npm \
                py311-pip \
                uv \
                py311-pynvim \
                py311-virtualenv \
                python \
                ripgrep \
                ruby \
                tmux \
                weechat \
                xsel \
                zsh
        fi

        if [[ ! -x "$(command -v chezmoi)" ]]; then
            (
                cd "${HOME}"
                chezmoi_installer="$(mktemp)"
                trap 'rm -f "${chezmoi_installer}"' EXIT
                curl \
                    --connect-timeout 15 \
                    --max-time 120 \
                    --retry 4 \
                    --retry-delay 2 \
                    --retry-max-time 180 \
                    -fsSL \
                    https://get.chezmoi.io \
                    -o "${chezmoi_installer}"
                sh "${chezmoi_installer}"
            )
        fi

        if [[ ! -x "$(command -v rtk)" ]]; then
            curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh
        fi

        if [[ ! -x "$(command -v herdr)" ]]; then
            curl -fsSL https://herdr.dev/install.sh | sh
        fi

        if [[ -x "$(command -v pip2)" ]]; then
            pip2 install --user \
                neovim
        fi

        # Debian has no uv package; the standalone installer covers it and anything else without one.
        if [[ ! -x "$(command -v uv)" ]]; then
            curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
            PATH="${HOME}/.local/bin:${PATH}"
        fi

        # A pipx uv would shadow the uv installed above, so drop it once another uv is on PATH.
        if type -aP uv | grep -v "^$(pipx environment --value PIPX_BIN_DIR 2> /dev/null)/uv$" > /dev/null; then
            pipx_uninstall uv
            hash -r
        fi
        # No longer used; drop copies earlier installs left behind.
        pipx_uninstall thefuck shell-gpt
        if [[ -x "$(command -v uv)" ]] && uv_tool_installed shell-gpt; then
            uv tool uninstall shell-gpt > /dev/null || echo "uv could not uninstall shell-gpt; continuing" >&2
        fi

        if [ -n "${NIX_PACKAGES:-}" ]; then
            echo "Python tools come from the Nix flake"
        elif [[ -x "$(command -v uv)" ]]; then
            uv_tool_install_missing ansible --with-executables-from ansible-core,ansible-lint
            # ansible-core and ansible-lint provide ansible's executables; pipx installed them separately.
            uv_tool_installed ansible && pipx_uninstall ansible-core ansible-lint
            uv_tool_install_missing ansible-navigator
            uv_tool_install_missing argcomplete
            uv_tool_install_missing bandit
            uv_tool_install_missing black
            uv_tool_install_missing flake8
            uv_tool_install_missing flake8-pyproject
            uv_tool_install_missing huggingface_hub
            uv_tool_install_missing isort
            uv_tool_install_missing molecule
            uv_tool_install_missing poetry
            uv_tool_install_missing pre-commit
            uv_tool_install_missing tmuxp
        elif [[ -x "$(command -v pip3)" ]]; then
            pip3 install --user \
                ansible \
                ansible-core \
                ansible-lint \
                argcomplete \
                bandit \
                black \
                flake8 \
                huggingface_hub \
                isort \
                neovim \
                poetry \
                tmuxp
        else
            echo "You need to install uv / pip3"
        fi

        # Official standalone Codex installer (no npm dependency).
        case "$(uname)" in
            Linux | Darwin)
                if [ -n "${AUTOMATED}" ]; then
                    curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh
                else
                    curl -fsSL https://chatgpt.com/codex/install.sh | sh
                fi
                ;;
            *)
                echo "Skipping Codex binary installation on this OS"
                ;;
        esac

        # TODO: install LTS node via NVM which is installed via ZSH.
        if [ -n "${NIX_PACKAGES:-}" ]; then
            echo "npm tools come from the Nix flake"
        elif [[ -x "$(command -v npm)" ]]; then
            npm install -g neovim || sudo npm install -g neovim
            npm install -g @bazel/bazelisk || sudo npm install -g @bazel/bazelisk

            # I set this up to use npx instead
            #npm install -g bash-language-server
        else
            echo "You need to install npm"
        fi

        if [[ -x "$(command -v gem)" ]]; then
            if ! gem install --no-document neovim; then
                echo "Unable to install the optional Neovim Ruby provider; continuing"
            fi
            if [ -n "${NIX_PACKAGES:-}" ]; then
                echo "TaskJuggler comes from the Nix flake"
            elif ! gem install --no-document taskjuggler; then
                echo "Unable to install the optional TaskJuggler tooling; continuing"
            fi
        else
            echo "You need to install gem"
        fi

        # Forcibly fix permissions on the GnuPG directory
        chmod u+rwx,go-rwx "${HOME}/.gnupg"

        # Restart dirmngr so a running one picks up the dirmngr.conf linked above.
        gpgconf --kill dirmngr 2> /dev/null || true

        # Pull GPG keys for max.ocull@protonmail.com
        gpg --receive-keys 9AC8DC8D17BA0401CBD0F4E16077844530A4A68E \
            || echo "Unable to fetch the max.ocull@protonmail.com GPG key; continuing"

        # AWS CLI Team. This key is required by the optional AWS CLI signature
        # verification below; keep it in the installer keyring.
        # A bare keyserver host name means hkp on port 11371, so name hkps explicitly.
        gpg --keyserver hkps://keyserver.ubuntu.com --receive-keys FB5DB77FD5C118B80511ADA8A6310ACC4672475C \
            || echo "Unable to fetch the AWS CLI GPG key; AWS CLI signature verification will fail"

        # Do not bulk-import unrelated Gentoo, FreeBSD, kernel, Arch, GitHub
        # CLI, or VeraCrypt keys here. None are used by this installer, and
        # some keyservers publish keys without user IDs (which makes GnuPG
        # fail with status 2 under `set -e`, as happened for Greg Kroah-Hartman).

        ;;
    *)
        echo "Skipping common utility installation"
        ;;
esac

setup_zsh

# Optional global agent toolkit (skills and shared guidance).
if confirm "Would you like to install the global agent toolkit? [y/N] " n; then
    mkdir -p "${HOME}/.agents"
    if [ ! -e "${HOME}/.agents/skills" ]; then
        ln -s "${MISC_DIR}/.agents/skills" "${HOME}/.agents/skills"
    fi
    if [ ! -e "${HOME}/.agents/hooks" ]; then
        ln -s "${MISC_DIR}/.agents/hooks" "${HOME}/.agents/hooks"
    fi
    add_managed_block() {
        local file="$1" block="$2" marker="miscellaneous-agent-toolkit"
        mkdir -p "$(dirname "$file")"
        touch "$file"
        if ! grep -q "BEGIN ${marker}" "$file"; then
            {
                printf '\n# BEGIN %s\n' "$marker"
                printf '%s\n' "$block"
                printf '# END %s\n' "$marker"
            } >> "$file"
        fi
    }
    add_managed_block "${HOME}/.codex/AGENTS.md" 'Use the skills linked from ~/.agents/skills when relevant; preserve user changes.'
    add_managed_block "${HOME}/.config/opencode/AGENTS.md" 'Use the skills linked from ~/.agents/skills when relevant; preserve user changes.'
    mkdir -p "${HOME}/.codex" "${HOME}/.config/opencode/plugins"
    if [ ! -e "${HOME}/.codex/hooks.json" ]; then
        ln -s "${MISC_DIR}/.codex/hooks.json" "${HOME}/.codex/hooks.json"
    else
        echo "Preserving unmanaged ${HOME}/.codex/hooks.json; project hooks remain available."
    fi
    if [ ! -e "${HOME}/.config/opencode/plugins/agent-hygiene.js" ]; then
        ln -s "${MISC_DIR}/.opencode/plugins/agent-hygiene.js" "${HOME}/.config/opencode/plugins/agent-hygiene.js"
    else
        echo "Preserving existing OpenCode agent-hygiene plugin."
    fi
    echo "Agent toolkit installed (managed symlink/config blocks)."
fi

# Integrations report agent sessions to herdr so panes can resume them.
if [[ -x "$(command -v herdr)" ]] && confirm "Would you like to install the herdr Codex/OpenCode integrations and skill? [y/N] " n; then
    herdr integration install codex || echo "herdr Codex integration failed" >&2
    herdr integration install opencode || echo "herdr OpenCode integration failed" >&2
    if [[ -x "$(command -v npx)" ]]; then
        # --agent is variadic, so it must come last.
        npx --yes skills add herdrdev/herdr --global --yes --skill herdr --agent codex opencode \
            || echo "herdr skill installation failed" >&2
    else
        echo "Skipping herdr skill: npx is not installed."
    fi
fi

headroom_active=0
# Only Headroom releases with `headroom install` can manage the persistent
# deployment.  Without a version floor, the resolver falls back to 0.2.15
# (proxy only) when onnxruntime has no wheels for the default Python (3.15 from
# Homebrew), so install with a Python that onnxruntime supports.  A pipx copy is
# replaced so that uv owns Headroom too.
headroom_spec='headroom-ai[all]>=0.44'
headroom_python='3.14'
headroom_supported() {
    command -v headroom > /dev/null 2>&1 && headroom install apply --help > /dev/null 2>&1
}
if confirm "Would you like to install Headroom for persistent Codex/OpenCode compression? [y/N] " n; then
    if command -v uv > /dev/null 2>&1; then
        if ! uv_tool_installed headroom-ai || ! headroom_supported; then
            # Distro uv builds may not download interpreters on demand.
            if uv python install "$headroom_python" \
                && uv tool install --force --python "$headroom_python" "$headroom_spec"; then
                pipx_uninstall headroom-ai
            else
                echo "uv could not install ${headroom_spec} with Python ${headroom_python}." >&2
            fi
        fi
        if ! headroom_supported; then
            echo "Skipping Headroom: no installed headroom-ai provides 'headroom install'." >&2
        elif headroom install apply --profile coding --preset persistent-service --scope provider --providers manual --target codex --target opencode \
            && curl -fsS --retry 10 --retry-delay 1 --retry-connrefused http://127.0.0.1:8787/readyz > /dev/null \
            && headroom wrap codex -- --version > /dev/null \
            && headroom wrap opencode -- --version > /dev/null; then
            headroom_active=1
            echo "Headroom is ready. Lifecycle: headroom install status|start|stop|restart|remove --profile coding"
        else
            echo "Headroom setup failed; rolling back the coding deployment." >&2
            headroom install remove --profile coding || true
        fi
    else
        echo "Skipping Headroom: uv is not installed."
    fi
fi

# Preserve the existing RTK integration when Headroom is declined. Headroom's
# provider adapters supersede the managed RTK wrapper but never remove RTK.
if [ "$headroom_active" -eq 0 ] && [[ -x "$(command -v rtk)" ]]; then
    # RTK writes its managed instructions under ~/.claude.  The Brew image
    # does not create that directory before running the installer.
    mkdir -p "${HOME}/.claude"
    rtk init --global
fi

confirm "Would you like to install AWS CLI (v2)? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        # The signed bundle below only contains Linux x86_64 binaries.
        if [[ "$(uname)" == "Darwin" ]]; then
            if [[ -x "$(command -v brew)" ]]; then
                brew_install awscli
            else
                echo "Skipping AWS CLI installation: Homebrew is not installed"
            fi
        else
            curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
            curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip.sig" -o "awscliv2.sig"

            gpg --verify "awscliv2.sig" "awscliv2.zip"
            unzip awscliv2.zip

            if [ -d "${HOME}/.local/share/aws-cli" ]; then
                ./aws/install --bin-dir "${HOME}/.local/bin" --install-dir "${HOME}/.local/share/aws-cli" --update
            else
                ./aws/install --bin-dir "${HOME}/.local/bin" --install-dir "${HOME}/.local/share/aws-cli"
            fi

            rm -rf awscliv2.zip awscliv2.sig aws

            AWS_CONFIG_FILE=/dev/null "${HOME}/.local/bin/aws" --version
        fi
        ;;
    *)
        echo "Skipping AWS CLI installation"
        ;;
esac

confirm "Would you like to add unofficial package repositories? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        if [[ -x "$(command -v dnf)" ]]; then
            # Avoid downloading the release RPMs again when they are already installed.
            if ! rpm --quiet -q rpmfusion-free-release; then
                sudo dnf install -y "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm"
            fi
            if ! rpm --quiet -q rpmfusion-nonfree-release; then
                sudo dnf install -y "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm"
            fi

            # Add repo for Brave
            sudo dnf config-manager addrepo --overwrite --from-repofile=https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo
            sudo rpm --import https://brave-browser-rpm-release.s3.brave.com/brave-core.asc

            # Add repo for Docker
            sudo dnf config-manager addrepo --overwrite --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo

            # Import PGP key for VeraCrypt.
            sudo rpm --import https://www.idrix.fr/VeraCrypt/VeraCrypt_PGP_public_key.asc

            # Add Copr repo for OpenVPN Connect
            ## This repo does not have an x64 build for Fedora 39 for some reason?
            ##sudo dnf copr enable dsommers/openvpn3
            # This one works:
            sudo dnf copr enable ojab/openvpn3

            # Add Copr repo for Bazel
            # This is WAY out of date. Do not use!

            # Add Github CLI repo
            sudo dnf config-manager addrepo --overwrite --from-repofile=https://cli.github.com/packages/rpm/gh-cli.repo

            # Update all the new repositories
            sudo dnf check-update --refresh

            if [ -n "${AUTOMATED}" ]; then
                response='n'
            else
                confirm "Would you like to install Brave? [y/N] " n || true
            fi
            case "$response" in
                [yY][eE][sS] | [yY])
                    sudo dnf install -y brave-browser
                    ;;
                *)
                    echo "Skipping Brave installation"
                    ;;
            esac

            if [ -n "${AUTOMATED}" ]; then
                response='n'
            else
                confirm "Would you like to install Docker? [y/N] " n || true
            fi
            case "$response" in
                [yY][eE][sS] | [yY])
                    sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
                    sudo systemctl enable docker
                    sudo systemctl start docker
                    ;;
                *)
                    echo "Skipping Docker installation"
                    ;;
            esac

            confirm "Would you like to install AWS Session Manager Plugin? [y/N] " n || true
            case "$response" in
                [yY][eE][sS] | [yY])
                    sudo dnf install -y https://s3.amazonaws.com/session-manager-downloads/plugin/latest/linux_64bit/session-manager-plugin.rpm
                    ;;
                *)
                    echo "Skipping AWS Session Manager Plugin installation"
                    ;;
            esac

            if [ -n "${AUTOMATED}" ]; then
                response='n'
            else
                confirm "Would you like to install Signal Desktop? [y/N] " n || true
            fi
            case "$response" in
                [yY][eE][sS] | [yY])
                    sudo dnf install -y flatpak
                    flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
                    flatpak install --user -y flathub org.signal.Signal
                    ;;
                *)
                    echo "Skipping Signal Desktop installation"
                    ;;
            esac
        elif [[ -x "$(command -v apt-get)" ]]; then
            # Install tools for adding repositories
            sudo apt-get install -y apt-transport-https

            # Make sure the keyrings directory exists
            sudo mkdir -p -m 755 /etc/apt/keyrings

            # Keys and repository for Kubernetes
            curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.30/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
            sudo chmod 644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg # allow unprivileged APT programs to read this keyring
            echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.30/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list
            sudo chmod 644 /etc/apt/sources.list.d/kubernetes.list # helps tools such as command-not-found to work correctly

            # Keys and repository for Helm
            curl https://baltocdn.com/helm/signing.asc | gpg --dearmor | sudo tee /usr/share/keyrings/helm.gpg > /dev/null
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian/ all main" | sudo tee /etc/apt/sources.list.d/helm-stable-debian.list

            # Keys and repository for Github CLI
            curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
            sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null

            sudo apt-get update

            confirm "Would you like to install AWS Session Manager Plugin? [y/N] " n || true
            case "$response" in
                [yY][eE][sS] | [yY])
                    curl "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/ubuntu_64bit/session-manager-plugin.deb" -o "session-manager-plugin.deb"
                    sudo dpkg -i "session-manager-plugin.deb"
                    rm -f "session-manager-plugin.deb"
                    ;;
                *)
                    echo "Skipping AWS Session Manager Plugin installation"
                    ;;
            esac

            confirm "Would you like to install Kubernetes? [y/N] " n || true
            case "$response" in
                [yY][eE][sS] | [yY])
                    sudo apt-get install -y kubectl
                    ;;
                *)
                    echo "Skipping Kubernetes installation"
                    ;;
            esac

            confirm "Would you like to install Helm? [y/N] " n || true
            case "$response" in
                [yY][eE][sS] | [yY])
                    sudo apt-get install -y helm
                    ;;
                *)
                    echo "Skipping Helm installation"
                    ;;
            esac

            confirm "Would you like to install Github CLI? [y/N] " n || true
            case "$response" in
                [yY][eE][sS] | [yY])
                    sudo apt-get install -y gh
                    ;;
                *)
                    echo "Skipping Github CLI installation"
                    ;;
            esac
        elif [[ -x "$(command -v pacman)" ]]; then
            echo "No repositories for pacman yet"
            # TODO: Set up yay.
        fi
        ;;
    *)
        echo "Skipping unofficial package repository installation"
        ;;
esac

if [ -n "${AUTOMATED}" ]; then
    response='n'
else
    confirm "Would you like to attempt an install of bspwm? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        if [[ -x "$(command -v dnf)" ]]; then
            # TODO: Fill the rest in.
            sudo dnf install \
                @base-x \
                bspwm \
                copyq \
                dunst \
                lxappearance \
                materia-gtk-theme \
                materia-kde \
                nitrogen \
                papirus-icon-theme \
                pcmanfm \
                qt6ct \
                rofi \
                sxhkd \
                sxiv \
                variety \
                yad \
                xarchiver \
                -y
        elif [[ -x "$(command -v apt-get)" ]]; then
            # NetworkManager pre-installed.
            sudo apt-get install \
                bspwm \
                copyq \
                dunst \
                lxappearance \
                materia-gtk-theme \
                materia-kde \
                murrine-themes \
                nitrogen \
                papirus-icon-theme \
                pcmanfm \
                qt6ct \
                rofi \
                sxhkd \
                sxiv \
                variety \
                xarchiver \
                xorg \
                yad \
                -y

            echo "You will need to build polybar from source: https://github.com/polybar/polybar/wiki/Compiling"
            echo "python-xcbgen may need to be changed to python3-xcbgen"
            sudo apt-get install -y build-essential git cmake cmake-data pkg-config python3-sphinx python3-packaging libcairo2-dev libxcb1-dev libxcb-util0-dev libxcb-randr0-dev libxcb-composite0-dev python-xcbgen xcb-proto libxcb-image0-dev libxcb-ewmh-dev libxcb-icccm4-dev libxcb-xkb-dev libxcb-xrm-dev libxcb-cursor-dev libasound2-dev libpulse-dev i3-wm libjsoncpp-dev libmpdclient-dev libcurl4-openssl-dev libnl-genl-3-dev

            echo "You will need to build picom from source: https://github.com/yshui/picom#build"
            sudo apt-get install -y libxext-dev libxcb1-dev libxcb-damage0-dev libxcb-xfixes0-dev libxcb-shape0-dev libxcb-render-util0-dev libxcb-render0-dev libxcb-randr0-dev libxcb-composite0-dev libxcb-image0-dev libxcb-present-dev libxcb-xinerama0-dev libxcb-glx0-dev libpixman-1-dev libdbus-1-dev libconfig-dev libgl1-mesa-dev libpcre2-dev libpcre3-dev libevdev-dev uthash-dev libev-dev libx11-xcb-dev
        elif [[ -x "$(command -v pacman)" ]]; then
            sudo pacman -Syu "$AUTOMATED_PACMAN_FLAGS" \
                bspwm \
                copyq \
                dunst \
                gtk-engine-murrine \
                kvantum-theme-materia \
                lxappearance \
                materia-gtk-theme \
                materia-kde \
                network-manager-applet \
                nitrogen \
                nm-connection-editor \
                papirus-icon-theme \
                pcmanfm-gtk3 \
                picom \
                polybar \
                qt6ct \
                rofi \
                sxhkd \
                variety \
                xarchiver \
                xorg-server \
                yad \
                --needed

            if [[ -x "$(command -v yay)" ]]; then
                yay -Syu "$AUTOMATED_PACMAN_FLAGS" \
                    ly \
                    nsxiv \
                    --needed
            fi
        elif [[ -x "$(command -v pkg)" ]]; then
            sudo pkg install \
                Kvantum-qt5 \
                bspwm \
                copyq \
                dunst \
                gtk-murrine-engine \
                lxappearance \
                ly \
                materia-gtk-theme \
                ncurses \
                nitrogen \
                nsxiv \
                papirus-icon-theme \
                pcmanfm-gtk3 \
                picom \
                pidof \
                polybar \
                qt6ct \
                rofi \
                sxhkd \
                variety \
                xarchiver \
                xorg \
                yad

            # Could not find these:
            #materia-kde \
            #network-manager-applet \
            #nm-connection-editor \
        fi

        #if [[ -x "$(command -v pip3)" ]]; then
        #pip3 install --user \
        #fi

        # copy service files
        #mkdir -p ~/.config/systemd/user/
        #cp -u services/redrum.service ~/.config/systemd/user/
        #cp -u services/redrum.timer ~/.config/systemd/user/

        # enable and start systemd timer
        #systemctl --user enable redrum.timer
        #systemctl --user start redrum.timer

        # the service can be triggered manually as well
        #systemctl --user start redrum
        ;;
    *)
        echo "Skipping bspwm installation"
        ;;
esac

if [ -n "${AUTOMATED}" ]; then
    response='n'
else
    confirm "Would you like to attempt an install of workstation utilities? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        if [[ -x "$(command -v dnf)" ]]; then
            packages=(
                brave-browser
                dex-autostart
                firefox
                flameshot
                fontawesome-fonts-all
                google-noto-color-emoji-fonts
                gparted
                inkscape
                libreoffice
                mpv
                nextcloud-client
                touchegg
                zathura
                zathura-pdf-mupdf
            )
            if [ -z "${NIX_PACKAGES:-}" ]; then
                packages+=(
                    p7zip
                    qalculate-gtk
                )
            fi
            sudo dnf install "${packages[@]}" -y
        elif [[ -x "$(command -v brew)" ]]; then
            # The rar, flameshot, and mpv casks were disabled for failing the
            # Gatekeeper check; unar extracts RAR archives and mpv is a formula.
            packages=(
                duti
                minikube
                mpv
                unar
            )
            if [ -z "${NIX_PACKAGES:-}" ]; then
                packages+=(
                    ffmpeg
                    p7zip
                    qalculate-gtk
                    qemu
                )
            fi
            brew_install "${packages[@]}"

            brew_install --cask \
                brave-browser \
                docker-desktop \
                font-fontawesome \
                font-noto-color-emoji \
                ghostty \
                inkscape \
                joplin \
                libreoffice \
                nextcloud \
                utm \
                veracrypt \
                vlc \
                wireshark-app

            # The flameshot cask is disabled (fails Gatekeeper); nixpkgs builds it for darwin.
            if [[ -x "$(command -v nix)" ]] && ! nix profile list 2> /dev/null | grep -q 'flameshot'; then
                nix profile add nixpkgs#flameshot
            fi

            if [[ -x "$HOME/.nix-profile/bin/flameshot" ]]; then
                flameshot_plist="$HOME/Library/LaunchAgents/org.flameshot.daemon.plist"
                mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
                cat > "$flameshot_plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>org.flameshot.daemon</string>
    <key>ProgramArguments</key>
    <array>
        <string>$HOME/.nix-profile/bin/flameshot</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>
    <key>ProcessType</key>
    <string>Interactive</string>
    <key>StandardOutPath</key>
    <string>$HOME/Library/Logs/flameshot.log</string>
    <key>StandardErrorPath</key>
    <string>$HOME/Library/Logs/flameshot.log</string>
</dict>
</plist>
EOF
                launchctl bootout "gui/$(id -u)/org.flameshot.daemon" 2> /dev/null || true
                launchctl bootstrap "gui/$(id -u)" "$flameshot_plist"
            fi

            # Spotlight/Launchpad skip Nix profile symlinks but index Finder aliases.
            if [[ -x "$(command -v nix)" ]] && [[ -d "$HOME/.nix-profile/Applications" ]]; then
                nix_apps="$HOME/Applications/Nix Apps"
                mkdir -p "$nix_apps"
                find "$nix_apps" -maxdepth 1 -name '*.app' -exec rm -rf {} +
                for app in "$HOME/.nix-profile/Applications/"*.app; do
                    [[ -e $app ]] || continue
                    nix shell nixpkgs#mkalias -c mkalias "$(readlink -f "$app")" "$nix_apps/$(basename "$app")"
                done
            fi

            # Make Ghostty the default app for shell scripts and executables.
            # duti -s is idempotent, so re-running only reasserts the handlers.
            if [[ "$(uname)" == "Darwin" ]] && [[ -x "$(command -v duti)" ]]; then
                duti -s com.mitchellh.ghostty public.unix-executable all
                duti -s com.mitchellh.ghostty com.apple.terminal.shell-script all
            fi
        elif [[ -x "$(command -v emerge)" ]]; then
            # Possibly missing: brave-browser, touchegg
            sudo emerge --noreplace \
                app-arch/p7zip \
                app-crypt/veracrypt \
                app-office/libreoffice \
                app-text/zathura \
                app-text/zathura-pdf-mupdf \
                media-fonts/fontawesome \
                media-fonts/noto-emoji \
                media-gfx/flameshot \
                media-gfx/inkscape \
                media-video/mpv \
                net-misc/nextcloud-client \
                sci-calculators/qalculate-gtk \
                sys-block/gparted \
                www-client/firefox \
                x11-misc/dex
        elif [[ -x "$(command -v apt-get)" ]]; then
            sudo apt-get install \
                dex \
                flameshot \
                fonts-font-awesome \
                fonts-noto-color-emoji \
                gparted \
                inkscape \
                libreoffice \
                mpv \
                nextcloud-desktop \
                p7zip-full \
                qalculate-gtk \
                touchegg \
                unrar \
                zathura \
                -y

            # TODO: Add ppa for veracrypt on Ubuntu
            # TODO: Add ppa for Brave on Ubuntu
        elif [[ -x "$(command -v pacman)" ]]; then
            sudo pacman -Syu "$AUTOMATED_PACMAN_FLAGS" \
                dex \
                flameshot \
                girara \
                gnome-keyring \
                inkscape \
                libreoffice-fresh \
                mpv \
                nextcloud-client \
                noto-fonts-emoji \
                otf-font-awesome \
                p7zip \
                qalculate-gtk \
                touchegg \
                unrar \
                veracrypt \
                zathura \
                zathura-pdf-mupdf \
                --needed
            if [[ -x "$(command -v yay)" ]]; then
                yay -Syu "$AUTOMATED_PACMAN_FLAGS" \
                    brave-bin \
                    --needed
            fi
        elif [[ -x "$(command -v pkg)" ]]; then
            # FreeBSD does not have dex
            sudo pkg install \
                flameshot \
                font-awesome \
                girara \
                gnome-keyring \
                inkscape \
                libreoffice \
                mpv \
                nextcloudclient \
                noto-emoji \
                qalculate-gtk \
                touchegg \
                unrar \
                veracrypt \
                zathura \
                zathura-pdf-mupdf
        fi

        if [[ ! -x "$(command -v brew)" ]]; then
            if [ -s /usr/share/applications/brave.desktop ]; then
                xdg-settings set default-web-browser brave.desktop
            elif [ -s /usr/share/applications/brave-browser.desktop ]; then
                xdg-settings set default-web-browser brave-browser.desktop
            fi

            # Install NordVPN CLI tool.
            sh <(curl -sSf https://downloads.nordcdn.com/apps/linux/install.sh)

            # Install/update Joplin
            curl https://raw.githubusercontent.com/laurent22/joplin/dev/Joplin_install_and_update.sh | bash
        fi

        # The macOS cask installs an app bundle rather than a command.
        if [[ ! -x "$(command -v veracrypt)" ]] && [ ! -d /Applications/VeraCrypt.app ]; then
            if [ -n "${AUTOMATED}" ]; then
                response='n'
            else
                confirm "You must manually download and install VeraCrypt. Would you like to go there now? [y/N] " n || true
            fi
            case "$response" in
                [yY][eE][sS] | [yY])
                    if [[ "$(uname)" == "Darwin" ]]; then
                        open 'https://veracrypt.eu/en/Downloads.html'
                    else
                        xdg-open 'https://veracrypt.eu/en/Downloads.html'
                    fi
                    ;;
                *)
                    echo "Skipping VeraCrypt installation"
                    ;;
            esac
        fi

        # Install yt-dlp, to nightly edition
        if [[ ! -x "$(command -v yt-dlp)" ]]; then
            mkdir -p "${HOME}/.local/bin"
            curl -L https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp -o ~/.local/bin/yt-dlp
            chmod a+rx ~/.local/bin/yt-dlp
            ~/.local/bin/yt-dlp --update-to nightly
        fi
        ;;
    *)
        echo "Skipping workstation utility installation"
        ;;
esac

if [ -n "${AUTOMATED}" ]; then
    response='n'
else
    confirm "Would you like to setup Gnome? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        # Set fonts for Gnome.
        if [[ ${XDG_CURRENT_DESKTOP:-} == "GNOME" ]]; then
            gsettings set org.gnome.desktop.interface font-name 'FreeSans 11'
            gsettings set org.gnome.desktop.interface document-font-name 'FreeSans 11'
            gsettings set org.gnome.desktop.interface monospace-font-name 'Hack Nerd Font Mono 11'

            if [ -s /usr/share/applications/brave.desktop ]; then
                xdg-settings set default-web-browser brave.desktop
            elif [ -s /usr/share/applications/brave-browser.desktop ]; then
                xdg-settings set default-web-browser brave-browser.desktop
            fi

            if [[ -x "$(command -v pacman)" ]]; then
                sudo pacman -Syu --needed "$AUTOMATED_PACMAN_FLAGS" \
                    gnome-browser-connector \
                    gnome-shell-extension-appindicator \
                    gnome-shell-extension-gsconnect
            elif [[ -x "$(command -v dnf)" ]]; then
                sudo dnf install \
                    gnome-shell-extension-appindicator \
                    gnome-shell-extension-blur-my-shell \
                    gnome-shell-extension-gsconnect \
                    -y
            fi

            extensions=(
                "appindicatorsupport@rgcjonas.gmail.com"
                "blur-my-shell@aunetx"
                "gsconnect@andyholmes.github.io"
                "clipboard-indicator@tudmotu.com"
                "HeadsetControl@lauinger-clan.de"
            )

            shell_version="$(gnome-shell --version | awk '{print $3}' | cut -d. -f1)"
            ext_tmp="$(mktemp -d)"

            for extension in "${extensions[@]}"; do
                # Check the filesystem, not `gnome-extensions list`: the running shell doesn't see
                # distro-packaged extensions installed moments ago, which caused duplicate downloads.
                if [[ ! -d "/usr/share/gnome-shell/extensions/${extension}" && ! -d "${HOME}/.local/share/gnome-shell/extensions/${extension}" ]]; then
                    # Not packaged by the distro; fetch the build for this shell version from extensions.gnome.org.
                    download_url="$(curl -fsSL "https://extensions.gnome.org/extension-info/?uuid=${extension}&shell_version=${shell_version}" \
                        | python3 -c 'import json,sys; print(json.load(sys.stdin).get("download_url") or "")' || true)"
                    if [[ -z $download_url ]]; then
                        echo "WARNING: no ${extension} build for GNOME Shell ${shell_version}; skipping"
                        continue
                    fi
                    curl -fsSL -o "${ext_tmp}/${extension}.zip" "https://extensions.gnome.org${download_url}"
                    gnome-extensions install --force "${ext_tmp}/${extension}.zip"
                fi
            done
            rm -rf "$ext_tmp"

            # Newly installed extensions are not visible to the running shell until the next login,
            # so `gnome-extensions enable` would fail. Add them to the enabled list directly instead.
            gsettings set org.gnome.shell disable-user-extensions false
            gsettings set org.gnome.shell enabled-extensions "$(
                gsettings get org.gnome.shell enabled-extensions | python3 -c '
import ast, sys
raw = sys.stdin.read().strip().removeprefix("@as ")
current = ast.literal_eval(raw) if raw else []
for ext in sys.argv[1:]:
    if ext not in current:
        current.append(ext)
print(repr(current))
' "${extensions[@]}"
            )"

            # Clear the bookmarks file
            printf "" > "${HOME}/.config/gtk-3.0/bookmarks"

            add_bookmark() {
                path="${1}"
                name="${2}"

                if [ -d "$path" ]; then
                    printf "file://%s %s\n" "$(realpath "$path")" "$name" >> "${HOME}/.config/gtk-3.0/bookmarks"
                fi
            }

            add_bookmark "${HOME}/src" "src"
            add_bookmark "${HOME}/aura/sc" "aura-sc"
            add_bookmark "${HOME}/aura/sc/fos-data-testsuite/archives" "Test Archives"
            add_bookmark "${HOME}/Nextcloud" "Nextcloud"

            printf "nfs://maxocull.com/src/flamenco flamenco@maxocull.com\n" >> "${HOME}/.config/gtk-3.0/bookmarks"
        fi
        ;;
    *)
        echo "Skipping font installation"
        ;;
esac

# st needs X11 and GNU install(1), so it is not offered on macOS.
if [ -n "${AUTOMATED}" ] || [[ "$(uname)" == "Darwin" ]]; then
    response='n'
else
    confirm "Would you like to attempt an install of Suckless Terminal (st)? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        if [[ -x "$(command -v yay)" ]]; then
            yay -Syu --needed "$AUTOMATED_PACMAN_FLAGS" \
                st-luke-git

            dex -c "$(command -v st)" "${HOME}/.local/share/applications/st.desktop"
        else
            if [[ -x "$(command -v dnf)" ]]; then
                sudo dnf install \
                    fontconfig-devel \
                    freetype-devel \
                    libX11-devel \
                    libXft-devel \
                    -y
            fi

            if [[ ! -d "${MISC_DIR}/../lukesmithxyz-st/" ]]; then
                git clone https://github.com/LukeSmithxyz/st.git "${MISC_DIR}/../lukesmithxyz-st/"
            fi
            (cd "${MISC_DIR}/../lukesmithxyz-st" && make && sudo make install)
            sudo install -Dm644 "${MISC_DIR}/scripts/st.desktop" /usr/share/applications/st.desktop
            xrdb "${MISC_DIR}/.Xdefaults"
        fi
        ;;
    *)
        echo "Skipping Suckless Terminal (st) installation"
        ;;
esac

if [[ -x "$(command -v pacman)" ]]; then
    if [ -n "${AUTOMATED}" ]; then
        response='n'
    else
        confirm "Would you like to attempt an install of XMRig suite? [y/N] " n || true
    fi
    case "$response" in
        [yY][eE][sS] | [yY])
            if [[ -x "$(command -v dnf)" ]]; then
                sudo dnf install -y \
                    cmake \
                    gcc \
                    gcc-c++ \
                    git \
                    hwloc-devel \
                    libstdc++-static \
                    libuv-static \
                    make \
                    msr-tools \
                    nyx \
                    openssl-devel \
                    tor
            elif [[ -x "$(command -v pacman)" ]]; then
                sudo pacman -Syu --needed "$AUTOMATED_PACMAN_FLAGS" \
                    msr-tools \
                    nyx \
                    tor

                if [[ -x "$(command -v yay)" ]]; then
                    yay -Syu --needed "$AUTOMATED_PACMAN_FLAGS" \
                        xmrig-donateless
                fi
            fi

            cat >> /etc/tor/torrc << EOF
ControlPort 9051
CookieAuthentication 1
CookieAuthFile /var/lib/tor/control_auth_cookie
CookieAuthFileGroupReadable 1
DataDirectoryGroupReadable 1
EOF

            if [[ -x "$(command -v dnf)" ]]; then
                sudo usermod -a -G toranon "$USER"
            elif [[ -x "$(command -v pacman)" ]]; then
                sudo usermod -a -G tor "$USER"
            fi
            echo "You will want to refresh your groups before running Nyx: newgrp tor"
            echo "To start Tor: sudo systemctl restart tor"
            ;;
        *)
            echo "Skipping xmrig suite installation"
            ;;
    esac
fi

confirm "Would you like to setup Git? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        if [[ ! -s "${HOME}/.gitconfig" ]]; then
            {
                printf "[user]\n\tname = Max O'Cull\n\temail = max.ocull@protonmail.com\n"
                printf "[alias]\n\tlogline = log --graph --pretty=format:'"
                echo -n '%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset'
                printf "' --abbrev-commit\n"
            } > "${HOME}/.gitconfig"
        fi

        # Setup Git LFS
        git lfs install
        git lfs install --system

        # Use delta to syntax-highlight normal Git output when it is installed.
        if command -v delta > /dev/null 2>&1; then
            git config --global core.pager delta
            git config --global interactive.diffFilter 'delta --color-only'
            git config --global delta.navigate true
        fi

        # Keep Neovim for the interactive two-file difftool and three-way merge tool.
        git config --global diff.tool nvimdiff
        git config --global diff.algorithm histogram
        git config --global merge.tool nvimdiff
        git config --global merge.conflictStyle zdiff3
        git config --global --add difftool.prompt false

        if [[ "$(uname)" == "Darwin" ]]; then
            git config --global credential.helper osxkeychain
        fi

        # Automatically set up remotes if they don't exist when pushing.
        git config --global push.autoSetupRemote true

        # Merge by default.
        git config --global pull.rebase false

        # Use `main` as default branch... so Github stops complaining.
        git config --global init.defaultBranch main

        # Enable use of Git LFS locks by default
        git config --global lfs.locksverify true

        # When you setup a GPG subkey for this machine, you'll use these:
        # git config --global user.signingkey 5E745B2A9C8F64736FA2CA73F8362D782F70AEAB
        # git config --global commit.gpgsign true

        if [ -z "${AUTOMATED}" ]; then
            if [[ ! -s "${HOME}/.ssh/id_rsa.pub" ]]; then
                ssh-keygen -t rsa -b 4096 -C "max.ocull@protonmail.com"
                eval "$(ssh-agent -s)"
                ssh-add "${HOME}/.ssh/id_rsa"
            fi

            if [[ "$(uname)" == "Darwin" ]]; then
                pbcopy < "${HOME}/.ssh/id_rsa.pub" && echo "Key copied to clipboard"
            else
                xsel --clipboard -i < "${HOME}/.ssh/id_rsa.pub" && echo "Key copied to clipboard"
            fi
            cat "${HOME}/.ssh/id_rsa.pub"
        fi
        ;;
    *)
        echo "Skipping Git setup"
        ;;
esac

confirm "Would you like to setup Rust? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

        # For Neovim
        rustup component add rust-analyzer
        ;;
    *)
        echo "Skipping Rust setup"
        ;;
esac

confirm "Would you like to setup Krew? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        (
            set -x
            cd "$(mktemp -d)" \
                && OS="$(uname | tr '[:upper:]' '[:lower:]')" \
                && ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/\(arm\)\(64\)\?.*/\1\2/' -e 's/aarch64$/arm64/')" \
                && KREW="krew-${OS}_${ARCH}" \
                && curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/${KREW}.tar.gz" \
                && tar zxvf "${KREW}.tar.gz" \
                && ./"${KREW}" install krew
        )
        ;;
    *)
        echo "Skipping Krew setup"
        ;;
esac

confirm "Would you like to setup Protobuf libraries? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        (
            version="27.2"
            if [[ "$(uname)" == "Darwin" ]]; then
                file="protoc-${version}-osx-universal_binary.zip"
            else
                file="protoc-${version}-linux-x86_64.zip"
            fi
            curl -LO "https://github.com/protocolbuffers/protobuf/releases/download/v${version}/${file}"
            unzip "${file}" -d "${HOME}/.local"
            rm -f "${file}"
        )
        ;;
    *)
        echo "Skipping Protobuf setup"
        ;;
esac

confirm "Would you like to setup Mikrotik's WinBox? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        mkdir -p "${HOME}/.local/share/mikrotik/"
        echo "Downloading ..."
        curl -fsSL 'https://mt.lv/winbox64' -o "${HOME}/.local/share/mikrotik/winbox"

        # Make a script to execute it.
        echo "#!/bin/sh" > "${HOME}/.local/bin/winbox"
        echo "wine64 ${HOME}/.local/share/mikrotik/winbox" >> "${HOME}/.local/bin/winbox"
        chmod +x "${HOME}/.local/bin/winbox"
        echo 'Succesfully installed, use winbox command to open'
        ;;
    *)
        echo "Skipping WinBox setup"
        ;;
esac

confirm "Would you like to setup Activity Watch? [y/N] " n || true
case "$response" in
    [yY][eE][sS] | [yY])
        mkdir -p "${HOME}/.local/opt/activitywatch/"
        echo "Downloading ..."
        curl -fSL 'https://github.com/ActivityWatch/activitywatch/releases/download/v0.13.2/activitywatch-v0.13.2-linux-x86_64.zip' -O "${HOME}/.local/opt/activitywatch/"
        unzip "${HOME}/.local/opt/activitywatch/activitywatch-v0.13.2-linux-x86_64.zip" -d "${HOME}/.local/opt/activitywatch/"

        mkdir -p "${HOME}/.local/bin/"
        ln -s "${HOME}/.local/opt/activitywatch/aw-qt" "${HOME}/.local/bin/aw-qt"

        # there are more smaller things to symlink here.
        # https://aur.archlinux.org/cgit/aur.git/tree/PKGBUILD?h=activitywatch-bin

        mkdir -p "${HOME}/.config/autostart/"
        ln -s "${HOME}/.local/opt/activitywatch/aw-qt.desktop" "${HOME}/.local/share/applications/aw-qt.desktop"
        ln -s "${HOME}/.local/opt/activitywatch/aw-qt.desktop" "${HOME}/.config/autostart/aw-qt.desktop"
        ;;
    *)
        echo "Skipping WinBox setup"
        ;;
esac

# TODO: Add lua-language-server via Nix instead of having a curl download
# https://github.com/LuaLS/lua-language-server
# https://repology.org/project/lua-language-server/versions

# WiFi regulatory setup edits Linux-only files with GNU sed.
if [[ "$(uname)" == "Darwin" ]]; then
    response='n'
else
    confirm "Would you like to setup WiFi? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        if [[ -x "$(command -v dnf)" ]]; then
            sudo dnf install -y \
                wpa_supplicant \
                wireless-regdb
        elif [[ -x "$(command -v emerge)" ]]; then
            sudo emerge --noreplace \
                net-wireless/wireless-regdb \
                net-wireless/wpa_supplicant
        elif [[ -x "$(command -v apt-get)" ]]; then
            sudo apt-get install -y \
                wpasupplicant \
                wireless-regdb
        elif [[ -x "$(command -v pacman)" ]]; then
            sudo pacman -Syu "$AUTOMATED_PACMAN_FLAGS" \
                wpa_supplicant \
                wireless-regdb \
                --needed
        elif [[ -x "$(command -v pkg)" ]]; then
            sudo pkg install \
                wpa_supplicant \
                wireless-regdb
        fi

        if sudo grep -q '^country=' /etc/wpa_supplicant/wpa_supplicant.conf; then
            sudo sed -i 's/^country=.*$/country=US/' /etc/wpa_supplicant/wpa_supplicant.conf
        else
            sudo echo "country=US" | sudo tee "/etc/wpa_supplicant/wpa_supplicant.conf"
        fi

        # TODO: Not used on Debian?
        sudo mkdir -p /etc/sysconfig/
        sudo echo "country=US" | sudo tee "/etc/sysconfig/regdomain"

        sudo echo "REGDOMAIN=US" | sudo tee "/etc/default/crda"

        # TODO: Supposedly this is needed on Arch Linux?
        sudo mkdir -p /etc/conf.d/
        sudo echo "WIRELESS_REGDOM=US" | sudo tee "/etc/conf.d/wireless-regdom"

        sudo mkdir -p /etc/modprobe.d/
        sudo echo "options cfg80211 ieee80211_regdom=US" | sudo tee "/etc/modprobe.d/regdom.conf"

        # TODO: is this right?
        if [[ -z "$(readlink -f /etc/localtime)" ]]; then
            sudo ln -sf /usr/share/zoneinfo/America/New_York /etc/localtime
        fi

        # Debug with this command:
        # udevadm monitor --environment kernel

        if [[ -x "$(command -v setregdomain)" ]]; then
            sudo setregdomain us
        fi

        if [[ -x "$(command -v iw)" ]]; then
            sudo iw reg set US
        fi
        ;;
    *)
        echo "Skipping WiFi setup"
        ;;
esac

# These are Linux system configurations (chrony, systemd, pacman, dnf).
if [[ "$(uname)" == "Darwin" ]]; then
    response='n'
else
    confirm "Would you like to install /etc/ configurations with root? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        sudo rm -f "/etc/chrony.conf"
        sudo cp -f "${MISC_DIR}/config/etc/chrony.conf" "/etc/chrony.conf"

        sudo rm -f "/etc/xdg/reflector/reflector.conf"
        sudo mkdir -p "/etc/xdg/reflector/"
        sudo cp -f "${MISC_DIR}/config/etc/xdg/reflector/reflector.conf" "/etc/xdg/reflector/reflector.conf"

        sudo rm -f "/etc/systemd/zram-generator.conf"
        sudo mkdir -p "/etc/systemd/"
        sudo cp -f "${MISC_DIR}/config/etc/systemd/zram-generator.conf" "/etc/systemd/zram-generator.conf"

        sudo rm -f "/etc/pacman.conf"
        sudo cp -f "${MISC_DIR}/config/etc/pacman.conf" "/etc/pacman.conf"

        sudo mkdir -p "/etc/pacman.d/hooks/"
        sudo rm -f "/etc/pacman.d/hooks/nvidia.hook"
        sudo cp -f "${MISC_DIR}/config/etc/pacman.d/hooks/nvidia.hook" "/etc/pacman.d/hooks/nvidia.hook"
        sudo rm -f "/etc/pacman.d/hooks/refind.hook"
        sudo cp -f "${MISC_DIR}/config/etc/pacman.d/hooks/refind.hook" "/etc/pacman.d/hooks/refind.hook"

        sudo rm -f "/etc/dnf/dnf.conf"
        sudo mkdir -p "/etc/dnf/"
        sudo cp -f "${MISC_DIR}/config/etc/dnf/dnf.conf" "/etc/dnf/dnf.conf"

        # NOTE: Skipped mkinitcpio because it's system dependent... use Chezmoi!
        ;;
    *)
        echo "Skipping installing configurations with root"
        ;;
esac

# This edits sshd_config with GNU sed and installs Xvfb, so it is Linux-only.
if [ -n "${AUTOMATED}" ] || [[ "$(uname)" == "Darwin" ]]; then
    response='n'
else
    confirm "Would you like to remotely share the clipboard over SSH on this system? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        # install xvfb, xauth, xsel for all systems
        if [[ -x "$(command -v dnf)" ]]; then
            sudo dnf install -y \
                xorg-x11-server-Xvfb \
                xorg-x11-xauth \
                xsel
        elif [[ -x "$(command -v emerge)" ]]; then
            # Possibly missing: xorg-x11-server-Xvfb
            sudo emerge --noreplace \
                x11-apps/xauth \
                x11-misc/xsel \
                x11-misc/xvfb-run
        elif [[ -x "$(command -v apt-get)" ]]; then
            sudo apt-get install -y \
                xauth \
                xvfb \
                xsel
        elif [[ -x "$(command -v pacman)" ]]; then
            sudo pacman -Syu --needed "$AUTOMATED_PACMAN_FLAGS" \
                xorg-xauth \
                xorg-server-xvfb \
                xsel
        elif [[ -x "$(command -v pkg)" ]]; then
            sudo pkg install \
                xauth \
                xorg-vfbserver \
                xsel
        fi

        # ensure that X11Forwarding yes is set in /etc/ssh/sshd_config
        if sudo grep -q '^X11Forwarding no' /etc/ssh/sshd_config; then
            sudo sed -i 's/^X11Forwarding no/X11Forwarding yes/' /etc/ssh/sshd_config
        else
            sudo echo "X11Forwarding yes" | sudo tee -a "/etc/ssh/sshd_config"
        fi
        ;;
    *)
        echo "Skipping remote clipboard setup"
        ;;
esac

if [[ "$(uname)" != "Darwin" ]]; then
    confirm "Would you like to setup system permissions? [y/N] " n || true
    case "$response" in
        [yY][eE][sS] | [yY])

            if [[ -x "$(command -v pw)" ]]; then
                sudo pw groupmod video -m "$USER"
                sudo pw groupmod docker -m "$USER"
                sudo pw groupmod wireshark -m "$USER"
                sudo pw groupmod wheel -m "$USER"
                sudo pw groupmod tty -m "$USER"
                sudo pw groupmod nordvpn -m "$USER"
                sudo pw groupmod dialout -m "$USER"
            else
                # TODO: Check that these are correct groupadd commands.
                sudo groupadd -r docker
                sudo usermod -a -G docker "$USER"

                sudo groupadd -r wireshark
                sudo usermod -a -G wireshark "$USER"

                sudo groupadd -r tty
                sudo usermod -a -G tty "$USER"

                sudo groupadd -r nordvpn
                sudo usermod -a -G nordvpn "$USER"

                sudo groupadd -r dialout
                sudo usermod -a -G dialout "$USER"

                sudo groupadd -r bluetooth
                sudo usermod -a -G bluetooth "$USER"
            fi
            ;;
        *)
            echo "Skipping permission setup"
            ;;
    esac
fi

if [ -n "${AUTOMATED}" ]; then
    response='n'
else
    confirm "Would you like to install fonts? [y/N] " n || true
fi
case "$response" in
    [yY][eE][sS] | [yY])
        if [[ -x "$(command -v yay)" ]]; then
            yay -Syu "$AUTOMATED_PACMAN_FLAGS" \
                all-repository-fonts \
                ttf-ms-fonts \
                --needed
        elif [[ -x "$(command -v dnf)" ]]; then
            sudo dnf install \
                dejavu-sans-fonts \
                google-carlito-fonts \
                google-roboto-slab-fonts \
                liberation-fonts \
                -y
        fi
        ./scripts/font-install.sh

        # Set fonts for Gnome.
        if [[ ${XDG_CURRENT_DESKTOP:-} == "GNOME" ]]; then
            gsettings set org.gnome.desktop.interface font-name 'FreeSans 11'
            gsettings set org.gnome.desktop.interface document-font-name 'FreeSans 11'
            gsettings set org.gnome.desktop.interface monospace-font-name 'Hack Nerd Font Mono 11'
        fi
        ;;
    *)
        echo "Skipping font installation"
        ;;
esac

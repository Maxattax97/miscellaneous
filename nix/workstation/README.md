# NixOS bspwm workstation VM

This is an x86_64 Linux NixOS evaluation guest. It uses the existing lockfile in
`nix/` and does not require running `install.sh`, applying Chezmoi, or switching the
host to NixOS.

## Inventory and scope

| Source inspected | Guest treatment |
| --- | --- |
| [Nix catalog](../packages.txt) | The headed guest includes all catalog entries through the same package environment as `./nix#all`. This includes development CLIs and some desktop tools. |
| [Platform installer](../../install.sh) | Includes conditional distro, Homebrew, language tool, and third-party installations. Additions to the catalog in this guest include Codex, Firefox, LibreOffice, Inkscape, mpv, Nextcloud, and desktop utilities. |
| [bspwm](../../dot_config/bspwm/executable_bspwmrc) and [sxhkd](../../dot_config/sxhkd/sxhkdrc) | The guest keeps the ten desktops, basic tiling settings, and familiar shortcuts in dedicated guest files. The existing dotfiles start host-specific processes and use local profiles, hardware, and scripts. |

This inventory describes repository sources. It does not establish everything
installed on the operator's machines. The pinned nixpkgs has removed Brave
and the VM uses Firefox. Signal, Steam, out-of-tree agent tools, personal
profiles and credentials, and hardware-specific services need a separate
package or migration decision. The guest does not run those installer branches.

## Open the headed VM

Use an x86_64 Linux host with Nix flakes enabled and a graphical session.
Budget 4 GiB of guest RAM and space for the Nix closure and guest disks.
A working KVM device speeds up boot. The QEMU wrapper can fall back to software
emulation where its platform permits it.

From the repository root:

```sh
vm_state=$(mktemp -d "${TMPDIR:-/tmp}/misc-workstation.XXXXXX")
nix build ./nix#workstation-vm --out-link "$vm_state/vm"
(
  cd "$vm_state"
  unset SHARED_DIR QEMU_NET_OPTS NIX_DISK_IMAGE
  QEMU_OPTS="-display gtk" ./vm/bin/run-misc-workstation-vm
)
```

LightDM logs in the disposable `desktop` user. The bspwm session starts with
a solid background and a Polybar strip showing workspaces I through X and the
launcher and terminal shortcuts. bspwm tiles the windows on each workspace.
Press Super+Enter for the terminal, Super+Space for the Rofi application launcher,
or Super+Backslash for the file manager. Click a workspace in the bar or press
Super+1 through Super+0 to switch. Add Shift to move the focused window there.
Close QEMU after the check. Use a fresh state directory to start with a fresh
guest disk. The guest uses a Nix store image, restricted networking with no
forwarded ports, and no SSH server. Do not supply a host home directory as a
share or put credentials in the guest.

## Exercise the desktop with NixOS test driver

```sh
nix build --print-build-logs --no-link --print-out-paths ./nix#workstation-smoke
```

This boots the same desktop module in a smaller test profile, waits for
LightDM, bspwm, and sxhkd, checks the bar, the ten desktop names, and representative
CLI tools, then exercises workspace switching, the launcher, and the terminal
through X11. It saves launcher and terminal screenshots. The driver runs in the builder, so a
headed host session is unnecessary. It needs an x86_64 Nix Linux builder
capable of NixOS VM tests. KVM speeds it up when available. The smoke test
also permits software emulation.

Use the manual **NixOS workstation smoke** workflow to run the same check in
CI. The job reports when the runner has no KVM device and uploads the desktop
screenshot on success. The smoke check does
not install every headed package or verify application sign-ins, hardware, or
visual appearance. Check the headed guest separately before adopting the
profile on other machines.

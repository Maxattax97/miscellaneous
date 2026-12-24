{ workstation }:
{
  name = "misc-workstation-smoke";
  # Also run on Linux builders without a KVM device, using QEMU software emulation.
  requiredFeatures.kvm = false;

  nodes.machine = { pkgs, ... }: {
    imports = [ workstation ];
    misc.workstation.fullToolset = false;
    environment.systemPackages = [ pkgs.xdotool pkgs.procps ];
    virtualisation.graphics = true;
  };

  testScript = ''
    machine.start()
    machine.wait_for_unit("display-manager.service")
    machine.wait_until_succeeds("pgrep -u desktop -x bspwm && pgrep -u desktop -x sxhkd", timeout=120)
    desktop = "runuser -u desktop -- env DISPLAY=:0 XAUTHORITY=/home/desktop/.Xauthority"
    machine.wait_until_succeeds(f"{desktop} bspc query -D --names | grep -qx X", timeout=120)
    assert machine.succeed(f"{desktop} bspc query -D --names").split() == [
        "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"
    ]
    machine.wait_until_succeeds(
        f"{desktop} xdotool search --onlyvisible --class '^Polybar$'", timeout=30
    )
    machine.succeed("git --version && nvim --version && rg --version && tmux -V")

    machine.succeed(f"{desktop} xdotool key --clearmodifiers super+2")
    machine.wait_until_succeeds(f"{desktop} bspc query -D -d focused --names | grep -qx II", timeout=30)
    machine.succeed(f"{desktop} xdotool key --clearmodifiers super+1")
    machine.wait_until_succeeds(f"{desktop} bspc query -D -d focused --names | grep -qx I", timeout=30)
    machine.succeed(f"{desktop} xdotool key --clearmodifiers super+space")
    machine.wait_until_succeeds(f"{desktop} xdotool search --onlyvisible --class '^Rofi$'", timeout=30)
    machine.screenshot("bspwm-launcher")
    machine.succeed(f"{desktop} xdotool key Escape")

    machine.succeed(f"{desktop} xdotool key --clearmodifiers super+Return")
    machine.wait_until_succeeds(
        f"{desktop} xdotool search --onlyvisible --name '^Miscellaneous terminal$'",
        timeout=30,
    )
    machine.screenshot("bspwm-terminal")
    machine.shutdown()
  '';
}

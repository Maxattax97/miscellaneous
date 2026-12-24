{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.misc.workstation;
in
{
  options.misc.workstation = {
    toolset = lib.mkOption {
      type = lib.types.package;
      description = "Existing miscellaneous package catalog, resolved for the guest.";
    };
    fullToolset = lib.mkEnableOption "the full package catalog and additional desktop applications" // {
      default = true;
    };
  };

  config = {
    networking.hostName = "misc-workstation";
    services.openssh.enable = false;
    security.sudo.enable = false;
    users.mutableUsers = false;
    # This only disables the privileged-account lockout assertion. The guest
    # uses LightDM autologin as desktop and has no administrative login.
    users.allowNoPasswordLogin = true;
    users.users.desktop = {
      isNormalUser = true;
      description = "Disposable workstation VM user";
      shell = pkgs.zsh;
    };
    programs.zsh.enable = true;

    services.xserver = {
      enable = true;
      displayManager.lightdm.enable = true;
      windowManager.bspwm = {
        enable = true;
        configFile = pkgs.writeShellScript "bspwmrc" (builtins.readFile ./bspwmrc.sh);
        # Keep the config in the guest closure even without the host store share.
        sxhkd.configFile = pkgs.writeText "sxhkdrc" (builtins.readFile ./sxhkdrc);
      };
    };
    services.displayManager = {
      defaultSession = "none+bspwm";
      autoLogin = {
        enable = true;
        user = "desktop";
      };
    };

    environment.etc."misc-workstation/polybar.ini".text = builtins.readFile ./polybar.ini;
    fonts.packages = [ pkgs.dejavu_fonts ];
    environment.systemPackages =
      (with pkgs; [
        st
        rofi
        pcmanfm
        polybar
        xsetroot
        dunst
        flameshot
        git
        neovim
        ripgrep
        tmux
      ])
      ++ lib.optionals cfg.fullToolset (
        [ cfg.toolset ]
        ++ (with pkgs; [
          codex
          firefox
          inkscape
          libreoffice
          mpv
          nextcloud-client
          copyq
          picom
        ])
      );

    virtualisation = {
      memorySize = 4096;
      cores = 2;
    };
    system.stateVersion = "26.05";
  };
}

{
  description = "Max's personal package profiles and NixOS bspwm evaluation VM";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      lines = lib.splitString "\n" (builtins.readFile ./packages.txt);
      rows = map (l: lib.filter (w: w != "") (lib.splitString " " l)) (
        lib.filter (l: l != "" && !lib.hasPrefix "#" l) lines
      );
      flags = r: if lib.length r > 2 then lib.splitString "," (lib.elemAt r 2) else [ ];
      pkgFor = pkgs: r: lib.getAttrFromPath (lib.splitString "." (lib.elemAt r 1)) pkgs;
      env =
        pkgs: name: keep:
        pkgs.buildEnv {
          inherit name;
          paths = map (pkgFor pkgs) (lib.filter keep rows);
          # Python tools share console scripts (ansible, ansible-lint, molecule) and toolchains overlap.
          ignoreCollisions = true;
        };
      forAll = f: lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
      vmSystem = "x86_64-linux";
      vmPkgs = nixpkgs.legacyPackages.${vmSystem};
      workstation = {
        imports = [ ./workstation/desktop.nix ];
        misc.workstation.toolset = env vmPkgs "misc-all" (_: true);
      };
      workstationVm = lib.nixosSystem {
        system = vmSystem;
        modules = [
          workstation
          "${nixpkgs}/nixos/modules/virtualisation/qemu-vm.nix"
          {
            virtualisation = {
              graphics = true;
              restrictNetwork = true;
              useHostCerts = false;
              useNixStoreImage = true;
            };
          }
        ];
      };
    in
    {
      nixosConfigurations.misc-workstation = workstationVm;
      packages = forAll (
        pkgs:
        rec {
          all = env pkgs "misc-all" (_: true);
          # For profiles that also hold a separate toolchain flake providing the `base` tools.
          personal = env pkgs "misc-personal" (r: !lib.elem "base" (flags r));
          default = all;
        }
        // lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == vmSystem) {
          workstation-vm = workstationVm.config.system.build.vm;
          workstation-smoke = vmPkgs.testers.runNixOSTest (import ./workstation/smoke.nix {
            inherit workstation;
          });
        }
      );
    };
}

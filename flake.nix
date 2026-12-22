{
  description = "CachyOS kernel";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs";
  };

  nixConfig = {
    extra-substituters = [ "https://xilo.plexuz.xyz/c/admin/main" ];
    extra-trusted-public-keys = [
      "xilo.plexuz.xyz/admin/main-1:nsKBG8CcrM2riqeEDUHEnsmdBhjGDs8pI6VU1R+4Ag0="
    ];
  };

  outputs =
    { self, nixpkgs }:
    let
      sources = import ./kernel-cachyos/sources.nix;
      system = "x86_64-linux";
      mkPackages =
        pkgs:
        let
          load =
            path:
            pkgs.lib.removeAttrs
              (pkgs.callPackage path {
                inherit sources;
              })
              [
                "override"
                "overrideDerivation"
              ];
        in
        load ./kernel-cachyos // load ./kernel-cachyos/packages.nix;

      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          allowInsecurePredicate = _: true;
        };
      };
      packageSet = mkPackages pkgs;
      updateSources = pkgs.writeShellApplication {
        name = "update-sources";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.git
          pkgs.jq
          pkgs.nix-prefetch-github
          pkgs.nix-prefetch-git
        ];
        text = builtins.readFile ./.github/scripts/update-sources.sh;
      };
      kernels = pkgs.lib.filterAttrs (_: pkgs.lib.isDerivation) packageSet;
    in
    {
      packages.${system} = kernels // {
        default = kernels.linux-cachyos;
      };

      apps.${system}.update-sources = {
        type = "app";
        program = pkgs.lib.getExe updateSources;
      };

      legacyPackages.${system} = packageSet;
      overlay = self.overlays.default;

      overlays.default = _final: _prev: {
        cachyosKernels = packageSet;
      };
    };
}

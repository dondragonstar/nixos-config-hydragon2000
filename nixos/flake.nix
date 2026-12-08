{
  description = "NixOS configuration";

  inputs = {

    nixpkgs.url = "nixpkgs/nixos-26.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    mangowm = {
      url = "github:mangowm/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # AyuGram Desktop. Deliberately does NOT follow our nixpkgs: the flake's
    # build needs `minizip-ng-compat`, which nixpkgs 26.05 no longer provides
    # (the source build fails to evaluate otherwise). Letting it use its own
    # pinned nixpkgs also means we get its prebuilt binary from the
    # ayugram-desktop.cachix.org cache instead of compiling Telegram locally.
    ayugram-desktop = {
      url = "github:ndfined-crp/ayugram-desktop";
      # Pin the nixpkgs revision from AyuGram's own flake.lock so the prebuilt
      # package in ayugram-desktop.cachix.org matches exactly; using a newer
      # nixpkgs would change the derivation and force a long local build.
      inputs.nixpkgs.url = "github:nixos/nixpkgs/78cc855faf4382e44b781c23bf9f456b924ef0e2";
    };

    # Luciole — the Noctalia team's own native Wayland file manager.
    # Deliberately does NOT follow our nixpkgs: the `cachix` branch points at
    # the newest commit CI has already built against its own unstable nixpkgs,
    # so installing/updating uses prebuilt binaries instead of compiling.
    luciole = {
      url = "github:noctalia-dev/luciole/cachix";
    };

  };

  outputs = { self, nixpkgs, home-manager, ... }@inputs:
    let
      # One NixOS configuration per folder under hosts/.
      # `system` can be overridden per host if the second machine is not
      # x86_64-linux.
      mkHost = { hostDir, username, system ? "x86_64-linux" }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          # Available to every NixOS module in this host.
          specialArgs = { inherit username; };
          modules = [
            ./modules/common.nix
            (./hosts + "/${hostDir}/default.nix")
            inputs.mangowm.nixosModules.mango
            inputs.luciole.nixosModules.default
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                extraSpecialArgs = { inherit inputs username; };
                users.${username} = import ./home/common.nix;
                backupFileExtension = "backup";
              };
            }
          ];
        };
    in
    {
      nixosConfigurations = {
        # Keep the old attribute name so `--flake /etc/nixos#nixos` and the
        # `flakeswitch` alias keep working unchanged.
        nixos = mkHost { hostDir = "laptop"; username = "hydragon2000"; };

        # After installing NixOS on the second PC and copying its generated
        # hardware-configuration.nix into hosts/desktop/, uncomment this:
        # desktop = mkHost { hostDir = "desktop"; };
      };

      # `nix develop` in this repo: the tools used by the 28-day lab.
      devShells.x86_64-linux.default =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.mkShell {
          packages = with pkgs; [
            nixd
            nixfmt
            jq
            nix-tree
            nix-output-monitor
            nix-index
            comma
          ];
          shellHook = ''
            echo "nix lab shell — try: nix eval --expr '1 + 1'"
          '';
        };

      # `nix fmt` uses this.
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;

      # Uncomment on Day 18 to make `nix flake check` actually build the system:
      # checks.x86_64-linux.system =
      #   self.nixosConfigurations.nixos.config.system.build.toplevel;
    };
}

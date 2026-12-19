{
  description = "NixOS configuration";

  inputs = {

    nixpkgs.url = "nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ─── Third-party flakes ──────────────────────────────────────────────
    mangowm = {
      url = "github:mangowm/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia team's Wayland file manager. Uses its own nixpkgs because the
    # `cachix` branch is prebuilt against unstable by CI.
    luciole = {
      url = "github:noctalia-dev/luciole/cachix";
    };

    helium = {
      url = "github:schembriaiden/helium-browser-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Keeps its own pinned nixpkgs on purpose: the prebuilt binary in
    # ayugram-desktop.cachix.org matches exactly that revision.
    ayugram-desktop = {
      url = "github:ndfined-crp/ayugram-desktop";
      inputs.nixpkgs.url = "github:nixos/nixpkgs/78cc855faf4382e44b781c23bf9f456b924ef0e2";
    };

    # Packages that track unstable, kept separate from the system release.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    antigravity-flake = {
      url = "github:Hy4ri/antigravity-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      # One NixOS configuration per folder under hosts/.
      mkHost =
        {
          hostDir,
          username,
          system ? "x86_64-linux",
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          # Passed to every module in this host.
          specialArgs = { inherit username inputs; };
          modules = [
            # Shared system configuration.
            ./modules/common.nix
            ./modules/desktop.nix
            ./modules/packages.nix

            # This machine's settings.
            (./hosts + "/${hostDir}/default.nix")

            # Third-party modules.
            inputs.mangowm.nixosModules.mango
            inputs.luciole.nixosModules.default
            home-manager.nixosModules.home-manager

            # User configuration (Home Manager).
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
        # Attribute name = hostname, so `--flake /etc/nixos#$(hostname)` works.
        nixos = mkHost {
          hostDir = "laptop";
          username = "hydragon2000";
        };
      };

      # `nix fmt` uses this.
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}

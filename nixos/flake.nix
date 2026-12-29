{
  description = "NixOS configuration";

  inputs = {
    # The NixOS release to follow. To upgrade, change 26.11 -> the next
    # release here and in home-manager below, then run `nix flake update`.
    nixpkgs.url = "nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # ─── Third-party flakes ──────────────────────────────────────────────
    # Mango compositor: the flake tracks nightly and includes its NixOS
    # module (nixpkgs only has the older stable 0.19.4).
    mangowm = {
      url = "github:mangowm/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Helium browser is not packaged in nixpkgs.
    helium = {
      url = "github:schembriaiden/helium-browser-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Zapfast Whatsapp client
    zapfast = {
      url = "github:crmne/zapfast";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Newer packages than the 26.11 release has: Luciole (file manager) and
    # Antigravity (IDE + CLI). Their binaries are in cache.nixos.org.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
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

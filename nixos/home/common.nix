{
  config,
  pkgs,
  inputs,
  username,
  ...
}:

{
  imports = [
    ./gtk.nix
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "26.05"; # keep at the release you first installed with

  # ─── User packages ───────────────────────────────────────────────────────
  home.packages = [
    # AyuGram (built via its flake; cache configured in modules/common.nix).
    inputs.ayugram-desktop.packages.${pkgs.system}.default

    # Google Antigravity IDE and CLI.
    inputs.antigravity-flake.packages.${pkgs.system}.antigravity-ide
    inputs.antigravity-flake.packages.${pkgs.system}.antigravity-cli
  ];

  # ~/.local/bin holds mango helper scripts.
  home.sessionPath = [ "${config.home.homeDirectory}/.local/bin" ];

  # Same cursor theme as the system (pkgs/future-cursors.nix).
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    name = "Future-cursors";
    size = 32;
    package = pkgs.callPackage ../pkgs/future-cursors.nix { };
  };

  # ─── Programs ────────────────────────────────────────────────────────────
  programs.git.enable = true;

  # `cd` into a project with .envrc loads its devShell automatically.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;
  };

  # Default applications (~/.config/mimeapps.list).
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = "dev.noctalia.luciole.desktop";
      "x-scheme-handler/file" = "dev.noctalia.luciole.desktop";

      "x-scheme-handler/http" = "helium.desktop";
      "x-scheme-handler/https" = "helium.desktop";
      "x-scheme-handler/chrome" = "helium.desktop";
      "text/html" = "helium.desktop";
      "application/x-extension-htm" = "helium.desktop";
      "application/x-extension-html" = "helium.desktop";
      "application/x-extension-shtml" = "helium.desktop";
      "application/xhtml+xml" = "helium.desktop";
      "application/x-extension-xhtml" = "helium.desktop";
      "application/x-extension-xht" = "helium.desktop";
      "text/markdown" = "Helix.desktop";
      "video/x-matroska" = "vlc.desktop";
      "image/gif" = "vlc.desktop";
      "image/png" = "helium.desktop";
      "x-scheme-handler/discord" = "vesktop.desktop";
      "x-scheme-handler/tg" = "userapp-AyuGram Desktop-0U4OZ3.desktop";
      "x-scheme-handler/tonsite" = "userapp-AyuGram Desktop-VUXOZ3.desktop";
    };
  };

  # ─── Shell ───────────────────────────────────────────────────────────────
  programs.bash = {
    enable = true;
    initExtra = ''
      # Helper scripts in ~/.local/bin (nixos-publish, mango-*, ...).
      case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) export PATH="$HOME/.local/bin:$PATH" ;;
      esac

      # Rebuild the system; on success snapshot /etc/nixos into ~/nixos-config.
      flakeswitch() {
        local attr
        attr="$(hostname)"
        sudo nixos-rebuild switch --flake "/etc/nixos#''${attr}" "$@" || return $?
        "$HOME/.local/bin/nixos-publish"
      }

      # Edit the config quickly: dotnix common|desktop|packages|host|home|gtk|flake
      dotnix() {
        local file
        case "$1" in
          common)   file=modules/common.nix ;;
          desktop)  file=modules/desktop.nix ;;
          packages) file=modules/packages.nix ;;
          host)     file=hosts/laptop/default.nix ;;
          home)     file=home/common.nix ;;
          gtk)      file=home/gtk.nix ;;
          flake)    file=flake.nix ;;
          *)
            echo "Usage: dotnix [common|desktop|packages|host|home|gtk|flake]"
            return 1
            ;;
        esac
        sudo hx "/etc/nixos/$file"
      }
    '';
  };

  # ─── Helix editor (+ Nix language support) ───────────────────────────────
  programs.helix = {
    enable = true;
    extraPackages = [
      pkgs.nixd
      pkgs.nixfmt
    ];
    languages = {
      language = [
        {
          name = "nix";
          auto-format = true;
        }
      ];
      language-server.nixd = {
        command = "nixd";
        args = [ "--semantic-tokens=true" ];
        config.nixd =
          let
            myFlake = "(builtins.getFlake (toString /etc/nixos))";
            nixosOpts = "${myFlake}.nixosConfigurations.nixos.options";
          in
          {
            nixpkgs.expr = "import ${myFlake}.inputs.nixpkgs { }";
            formatting.command = [ "nixfmt" ];
            options = {
              nixos.expr = nixosOpts;
              home-manager.expr = "${nixosOpts}.home-manager.users.type.getSubOptions []";
            };
          };
      };
    };
  };

  programs.vesktop = {
    enable = true;
    vencord.settings = {
      autoUpdate = true;
      autoUpdateNotification = true;
      plugins = {
        ClearURLs.enabled = true;
        FixYoutubeEmbeds.enabled = true;
      };
    };
  };
}

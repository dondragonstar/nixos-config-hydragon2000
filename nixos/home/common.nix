{ config, pkgs, inputs, username, ... }:

{
  imports = [
    ./gtk.nix
    inputs.zen-browser.homeModules.default
  ];
  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "26.05";

  # AyuGram Desktop — built from upstream source via its own flake (ahead of
  # the nixpkgs telegram-desktop override). The matching binary cache is set up
  # in modules/common.nix.
  home.packages = [
    inputs.ayugram-desktop.packages.${pkgs.system}.default
  ];

  # ~/.local/bin holds nixos-publish and the mango helper scripts.
  home.sessionPath = [ "${config.home.homeDirectory}/.local/bin" ];

  # Future dark cursor theme. The same theme is also packaged in
  # modules/common.nix (systemPackages) so the greeter and system apps can use
  # it; both take their files from future-cursors/dist, i.e. the exact same
  # store path.
  home.pointerCursor = {
    gtk.enable = true;
    x11.enable = true;
    name = "Future-cursors";
    size = 32;
    package = pkgs.runCommand "future-cursors" {
      preferLocalBuild = true;
      allowSubstitutes = false;
    } ''
      mkdir -p $out/share/icons
      cp -r ${../future-cursors/dist} $out/share/icons/Future-cursors
    '';
  };

  programs.git.enable = true;

  # direnv + nix-direnv: `cd` into a project with a .envrc and the devShell
  # loads automatically. This is the Day 17 habit.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;
  };

  # Optional: ActivityWatch (automatic time tracking for the Sunday review).
  # It is an HM module, not a NixOS module. On Wayland the window watcher is
  # limited, so start with the AFK watcher and check:
  #   systemctl --user status 'activitywatch*'
  # services.activitywatch = {
  #   enable = true;
  #   watchers.aw-watcher-afk = { };
  # };

  # ─── Default applications ────────────────────────────────────────────────
  # Luciole is the file manager; Thunar is not installed. Home Manager now
  # owns ~/.config/mimeapps.list (the old runtime-written file is backed up
  # as mimeapps.list.backup on the next switch).
  #
  # The browser/chat entries reproduce what Zen, Vesktop and AyuGram had
  # written at runtime, so enabling this does not silently drop them.
  # AyuGram's desktop-file names are generated at runtime, hence the suffixes.
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = "dev.noctalia.luciole.desktop";
      "x-scheme-handler/file" = "dev.noctalia.luciole.desktop";

      "x-scheme-handler/http" = "zen-beta.desktop";
      "x-scheme-handler/https" = "zen-beta.desktop";
      "x-scheme-handler/chrome" = "zen-beta.desktop";
      "text/html" = "zen-beta.desktop";
      "application/x-extension-htm" = "zen-beta.desktop";
      "application/x-extension-html" = "zen-beta.desktop";
      "application/x-extension-shtml" = "zen-beta.desktop";
      "application/xhtml+xml" = "zen-beta.desktop";
      "application/x-extension-xhtml" = "zen-beta.desktop";
      "application/x-extension-xht" = "zen-beta.desktop";
      "text/markdown" = "Helix.desktop";
      "video/x-matroska" = "vlc.desktop";
      "image/gif" = "vlc.desktop";
      "image/png" = "zen-beta.desktop";
      "x-scheme-handler/discord" = "vesktop.desktop";
      "x-scheme-handler/tg" = "userapp-AyuGram Desktop-0U4OZ3.desktop";
      "x-scheme-handler/tonsite" = "userapp-AyuGram Desktop-VUXOZ3.desktop";
    };
  };

  programs.bash = {
    enable = true;
    shellAliases = {
      willthiswork = "echo This does work!";
    };
    initExtra = ''
      # Local helper scripts: nixos-publish, mango-bar-fullscreen, ...
      case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) export PATH="$HOME/.local/bin:$PATH" ;;
      esac

      # Rebuild; only if it succeeds, snapshot /etc/nixos into ~/nixos-config.
      flakeswitch() {
        local attr
        attr="$(hostname)"
        sudo nixos-rebuild switch --flake "/etc/nixos#''${attr}" "$@" || return $?
        "$HOME/.local/bin/nixos-publish"
      }

      dotnix() {
        case "$1" in
          common)
            sudo hx /etc/nixos/modules/common.nix
            ;;
          host)
            sudo hx /etc/nixos/hosts/laptop/default.nix
            ;;
          home)
            sudo hx /etc/nixos/home/common.nix
            ;;
          flake)
            sudo hx /etc/nixos/flake.nix
            ;;
          *)
            echo "Usage: dotnix [common|host|home|flake]"
            ;;
        esac
      }
    '';
  };
  
  programs.zen-browser = {
    enable = true;
  };
  
  programs.helix = {
    enable = true;
    extraPackages = [ pkgs.nixd pkgs.nixfmt ];
    languages = {
      language = [
        {
          name = "nix";
          auto-format = true;
        }
      ];
      language-server = {
        nixd = {
          command = "nixd";
          args = [ "--semantic-tokens=true" ];
          config.nixd =
            let
              # This flake (was previously a copy-pasted path from someone
              # else's machine, /home/brisingr/nixos-config, which made helix
              # report errors for every option lookup).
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

# System-wide packages and fonts.
# User-only programs (Helix, Vesktop, AyuGram, ...) live in home/common.nix.
{ pkgs, inputs, ... }:

let
  future-cursors = pkgs.callPackage ../pkgs/future-cursors.nix { };
  orbital-sddm-theme = pkgs.callPackage ../pkgs/orbital-sddm-theme.nix { };
in
{
  environment.systemPackages = with pkgs; [
    future-cursors
    orbital-sddm-theme

    # ─── Everyday tools ──────────────────────────────────────────────────
    kitty
    helix
    fuzzel
    wget
    git
    rsync
    curl
    brightnessctl
    glib # gdbus, used by ~/.local/bin/mango-layout-osd
    python3
    nodejs
    rustc
    cargo
    gcc

    # ─── Desktop applications ────────────────────────────────────────────
    adwaita-icon-theme
    gnome-themes-extra
    power-profiles-daemon
    noctalia
    udiskie
    polkit_gnome
    lxsession
    lxappearance
    vlc
    gimp
    btop
    onlyoffice-desktopeditors
    xwayland-satellite
    android-tools
    inputs.helium.packages.${pkgs.system}.default

    # GUI sudo prompt for scripts/agents without a terminal:
    #   sudo-gui <cmd>   pops up a password dialog and runs <cmd> as root.
    zenity
    (writeShellScriptBin "sudo-askpass" (builtins.readFile ./sudo-askpass.sh))
    (writeShellScriptBin "sudo-gui" ''
      exec env SUDO_ASKPASS=/run/current-system/sw/bin/sudo-askpass \
        /run/wrappers/bin/sudo -A "$@"
    '')

    # ─── Nix tooling ─────────────────────────────────────────────────────
    nix-tree # explore a store path's closure
    nix-output-monitor # `nom build`: readable build output
    nix-index # `nix-locate`: which package owns a file
    comma # `, hello`: run a package without installing it
    skopeo # inspect/copy container images
    jq
    yq
    gh # GitHub CLI
    nixos-shell # disposable VM
    nixos-generators # iso/qcow2/raw images
    nixfmt # `nix fmt`
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
    nerd-fonts.noto
    corefonts
  ];
}

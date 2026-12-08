# GTK look: dark base, blue accents, Papirus icons with blue folders.
#
# This is the theme/icon half of the old home/thunar.nix. The Thunar-specific
# CSS and xfconf settings are gone with Thunar; Luciole uses the same GTK
# theme, icons and dark-mode preference.
{ pkgs, ... }:

{
  # ─── 1. GTK look: dark base, blue accents ────────────────────────────────
  gtk = {
    enable = true;

    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };

    # Papirus icons with BLUE folders — the nixpkgs package does this
    # natively at build time (papirus-folders -C blue), fully declarative.
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme.override { color = "blue"; };
    };

    # Palette: Catppuccin Mocha dark with its blue as the accent.
    gtk3.extraCss = ''
      /* Blue accents — used by selections, highlights, checks, etc. */
      @define-color accent_color #89b4fa;
      @define-color accent_bg_color #89b4fa;
      @define-color accent_fg_color #1e1e2e;
    '';
  };

  # ─── 2. Dark mode for Wayland portals & GTK apps ──────────────────────────
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    gtk-theme = "adw-gtk3-dark";
    icon-theme = "Papirus-Dark";
  };
}

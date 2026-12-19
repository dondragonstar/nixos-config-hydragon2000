# GTK look: dark base, blue accents, Papirus icons with blue folders.
{ pkgs, ... }:

{
  gtk = {
    enable = true;

    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };

    # Papirus icons with blue folders, recolored at build time.
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme.override { color = "blue"; };
    };

    # Catppuccin Mocha blue as the accent colour.
    gtk3.extraCss = ''
      @define-color accent_color #89b4fa;
      @define-color accent_bg_color #89b4fa;
      @define-color accent_fg_color #1e1e2e;
    '';
  };

  # Dark mode for GTK apps and portals.
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    gtk-theme = "adw-gtk3-dark";
    icon-theme = "Papirus-Dark";
  };
}

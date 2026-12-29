# GTK look: dark base, blue accents, Colloid icons that follow the palette.
{ pkgs, ... }:

{
  gtk = {
    enable = true;

    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };

    # Colloid declares FollowsColorScheme=true, so apps that support it
    # (Luciole) recolour folders/icons from the active palette (Noctalia).
    iconTheme = {
      name = "Colloid-Dark";
      package = pkgs.colloid-icon-theme;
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
    icon-theme = "Colloid-Dark";
  };
}

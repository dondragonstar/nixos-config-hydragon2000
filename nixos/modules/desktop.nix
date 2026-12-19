# Desktop, compositor, audio and other user-facing services for every host.
{ pkgs, ... }:

{
  # ─── Login screen (SDDM) ─────────────────────────────────────────────────
  services.displayManager.sddm = {
    enable = true;
    package = pkgs.kdePackages.sddm;
    theme = "orbital"; # packaged in modules/packages.nix
    wayland.enable = true;
    # Weston's hardware cursor is invisible on the NVIDIA driver; kwin_wayland
    # falls back to a software cursor.
    wayland.compositor = "kwin";
    extraPackages = with pkgs.kdePackages; [
      qtsvg
      qt5compat
      qtdeclarative
    ];
  };

  # Environment for the display manager so icons/cursors can be found.
  systemd.services.display-manager.environment = {
    XCURSOR_PATH = "/run/current-system/sw/share/icons";
    XDG_DATA_DIRS = "/run/current-system/sw/share";
  };

  # ─── Desktop session ─────────────────────────────────────────────────────
  programs.mango.enable = true;
  services.displayManager.defaultSession = "mango";

  # Wayland screen sharing via fuzzel picker.
  xdg.portal.wlr.settings.screencast = {
    chooser_type = "dmenu";
    chooser_cmd = "${pkgs.fuzzel}/bin/fuzzel -d -p 'Share:'";
    max_fps = 30;
  };

  # Cursor theme used by the greeter (packaged in modules/packages.nix).
  xdg.icons.fallbackCursorThemes = [ "Future-cursors" ];

  # ─── Audio, Bluetooth, power ─────────────────────────────────────────────
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true; # realtime priority for PipeWire

  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.libinput.enable = true;

  # ─── Desktop integration ─────────────────────────────────────────────────
  services.dbus.enable = true;
  security.polkit.enable = true;
  services.gnome.gnome-keyring.enable = true; # secrets for apps/Flatpak
  services.accounts-daemon.enable = true; # user list/avatars in SDDM
  services.avahi.enable = true; # mDNS / network printers

  programs.dconf.enable = true; # backs home/gtk.nix
  services.flatpak.enable = true;

  # Filesystem helpers: automounting, Trash/remote folders, thumbnails.
  services.udisks2.enable = true;
  services.gvfs.enable = true;
  services.tumbler.enable = true;
  programs.luciole.enable = true; # file manager
}

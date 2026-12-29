# Desktop, compositor, audio and other user-facing services for every host.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  unstable = import inputs.nixpkgs-unstable {
    system = pkgs.system;
    config.allowUnfree = true;
  };

  # Custom Ly 1.5.0 config with [lbl:*] telemetry sections and the Moonlit
  # Torii LuaJIT shader (./ukiyo.lua). Overrides ly.nix's flat globalSection.
  lyConfig = pkgs.writeText "config.ini" ''
    animation = lua
    animation_frame_delay = 5
    animation_timeout_sec = 0
    lua_animation_file = /etc/ly/ukiyo.lua

    # Exact colors mirrored from console.colors below (zero VT quantization)
    full_color = true
    bg = 0x000B0E14
    fg = 0x00D8D2C7
    border_fg = 0x00C94F4D
    error_bg = 0x000B0E14
    error_fg = 0x01E06558
    blank_box = false
    hide_borders = true
    box_title = null
    box_position_h = 0.5
    box_position_v = 0.40
    margin_box_h = 3
    margin_box_v = 1
    edge_margin = 1
    asterisk = 0x2022
    text_in_center = true
    default_input = password
    shell = false
    bigclock = none
    clock = %a %d %b  %H:%M
    battery_id = null
    vi_mode = true
    vi_default_mode = insert
    tty = 1

    corner_top_left = null
    corner_top_right = clock numlock,capslock
    corner_bottom_left = null
    corner_bottom_right = lbl:kernel,lbl:uptime

    # Required NixOS paths (matching nixpkgs modules/services/display-managers/ly.nix)
    shutdown_cmd = /run/current-system/systemd/bin/systemctl poweroff
    restart_cmd = /run/current-system/systemd/bin/systemctl reboot
    service_name = ly
    path = /run/current-system/sw/bin
    term_reset_cmd = ${pkgs.ncurses}/bin/tput reset
    term_restore_cursor_cmd = ${pkgs.ncurses}/bin/tput cnorm
    waylandsessions = ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions
    xsessions = ${config.services.displayManager.sessionData.desktops}/share/xsessions
    setup_cmd = ${config.services.displayManager.sessionData.wrapper}
    brightness_up_cmd = ${lib.getExe pkgs.brightnessctl} -q -n s +10%
    brightness_down_cmd = ${lib.getExe pkgs.brightnessctl} -q -n s 10%-

    [lbl:kernel]
    cmd = ${pkgs.coreutils}/bin/uname -r
    refresh = 0

    [lbl:uptime]
    cmd = ${pkgs.procps}/bin/uptime -p | ${pkgs.gnused}/bin/sed 's/^up //'
    refresh = 1080
  '';
in
{
  # ─── Linux TTY palette & font (Sumi-e / Moonlit Torii) ───────────────────
  # Paired 1:1 with Ly's ukiyo.lua so all 16 VT colors match with zero banding.
  console = {
    earlySetup = true;
    packages = [ pkgs.terminus_font ];
    font = "ter-i16n"; # full CP437 box/block/half-block glyphs; 240x67 on 1080p
    colors = [
      "0b0e14" # 0:  Sumi Ink (background)
      "c94f4d" # 1:  Vermilion (torii)
      "6b8e78" # 2:  Pine Moss
      "d9b26f" # 3:  Antique Gold (moon rim & tablet)
      "2c3e5e" # 4:  Indigo Dusk (far ridge & lake)
      "d88ca0" # 5:  Sakura Rose (mid petals)
      "6d8ba6" # 6:  Moon Mist
      "d8d2c7" # 7:  Rice Paper (primary text & snow)
      "252b3b" # 8:  Charcoal (mountain shadow & dim stars)
      "e06558" # 9:  Torii Crimson (bright vermilion)
      "8aa892" # 10: Pale Sage
      "edd6a6" # 11: Warm Ivory (moonlight & reflection)
      "4a648a" # 12: Slate Blue (horizon & ridge)
      "f2b8c6" # 13: Petal Blush (foreground sakura)
      "9cb8d4" # 14: Frost Mist (bright mist & cool stars)
      "f4efe6" # 15: Full Moon (core & twinkle stars)
    ];
  };

  # ─── Login screen (Ly TUI display manager + Moonlit Torii Lua shader) ────
  # Keep default x11Support = true so Nix uses the cached binary instead of rebuilding.
  services.displayManager.ly.enable = true;

  environment.etc = {
    "ly/config.ini".source = lib.mkForce lyConfig;
    "ly/ukiyo.lua".source = ./ukiyo.lua;
  };

  # Environment for the display manager so icons/cursors can be found.
  systemd.services.display-manager.environment = {
    XCURSOR_PATH = "/run/current-system/sw/share/icons";
    XDG_DATA_DIRS = "/run/current-system/sw/share";
  };

  # ─── Desktop session (Mango + Noctalia) ──────────────────────────────────
  programs.mango.enable = true;
  services.displayManager.defaultSession = "mango";

  programs.noctalia = {
    enable = true;
    package = unstable.noctalia;
    recommendedServices.enable = true;
    # Leave systemd.enable = false while Mango launches it via exec_once=noctalia.
  };

  # Wayland screen sharing via fuzzel picker (Mango), plus Luciole file picker.
  xdg.portal = {
    extraPortals = [ unstable.luciole ];
    config.common."org.freedesktop.impl.portal.FileChooser" = [
      "luciole"
      "gtk"
    ];
    wlr.settings.screencast = {
      chooser_type = "dmenu";
      chooser_cmd = "${pkgs.fuzzel}/bin/fuzzel -d -p 'Share:'";
      max_fps = 30;
    };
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
  services.accounts-daemon.enable = true; # user list/avatars in the greeter
  services.avahi.enable = true; # mDNS / network printers

  programs.dconf.enable = true; # backs home/gtk.nix
  services.flatpak.enable = true;

  # Filesystem helpers: automounting, Trash/remote folders, thumbnails.
  services.udisks2.enable = true;
  services.gvfs.enable = true;
  services.tumbler.enable = true;
}

# Shared system settings for every machine: account, locale, Nix itself.
#   Desktop / services ....... modules/desktop.nix
#   Installed packages ....... modules/packages.nix
#   Machine-specific stuff ... hosts/<host>/default.nix
{
  config,
  pkgs,
  username,
  ...
}:

{
  # ─── User account ────────────────────────────────────────────────────────
  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  # ─── Networking & locale ─────────────────────────────────────────────────
  networking.networkmanager.enable = true;

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # ─── Nix settings ────────────────────────────────────────────────────────
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    # Third-party binary caches (the daemon ignores caches a flake asks for,
    # so they must be trusted here):
    #   ayugram-desktop -> prebuilt AyuGram
    #   noctalia        -> Noctalia + Luciole
    extra-substituters = [
      "https://ayugram-desktop.cachix.org"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "ayugram-desktop.cachix.org-1:AZ5EqHrJsAKL5YkZYLPEsb1FdD9QlypUwQ0REcJftgA="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  nixpkgs.config.allowUnfree = true;

  # Weekly garbage collection: keep the last 7 days of generations.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  # Lets binaries downloaded outside Nix (e.g. curl installers) run here.
  programs.nix-ld.enable = true;

  # ─── Graphics userspace (driver selection is per host) ───────────────────
  hardware.graphics.enable = true;

  # Make `sudo hx` use the same Helix config as the normal user.
  systemd.tmpfiles.rules = [
    "d /root/.config 0755 root root -"
    "L+ /root/.config/helix - - - - /home/${username}/.config/helix"
  ];
}

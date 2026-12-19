{ stdenvNoCC, fetchFromGitHub }:

# Orbital clock SDDM theme (https://github.com/Rizmi/orbital-clock-sddm).
# SDDM finds themes under /run/current-system/sw/share/sddm/themes, so it is
# enough to install this package via environment.systemPackages.
stdenvNoCC.mkDerivation rec {
  pname = "orbital-sddm-theme";
  version = "c5d7e33";

  src = fetchFromGitHub {
    owner = "Rizmi";
    repo = "orbital-clock-sddm";
    rev = "c5d7e33bb3eb1aedfc675c54cddbbc38c062e545";
    hash = "sha256-fV68huEmZWARJHL4jv4N6GS6y4ZeKf9yWyjthBbzg+0=";
  };

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    mkdir -p $out/share/sddm/themes
    cp -r $src/orbital $out/share/sddm/themes/orbital
  '';

  meta.platforms = [ "x86_64-linux" ];
}

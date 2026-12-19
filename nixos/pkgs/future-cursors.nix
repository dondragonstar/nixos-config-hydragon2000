{ runCommand }:

# Future-cursors icon theme (https://github.com/yeyushengfan258/Future-cursors),
# packaged from the vendored copy in assets/future-cursors.
# Used both system-wide (modules/packages.nix) and by Home Manager
# (home/common.nix); both build the same derivation.
runCommand "future-cursors"
  {
    preferLocalBuild = true;
    allowSubstitutes = false;
  }
  ''
    mkdir -p $out/share/icons
    cp -r ${../assets/future-cursors/dist} $out/share/icons/Future-cursors
  ''

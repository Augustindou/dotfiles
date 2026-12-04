{ callPackage, qt6, wayland, wayland-scanner, wayland-protocols }:
callPackage ./omarchy-qt-app.nix { } {
  pname = "omaview";
  version = "0.1.2";
  hash = "sha256-+ZuJPfMCNDM2UT1+fXPCu9IAw3pn0HLzTJVa5MQ2SNs=";
  description = "Omarchy's picture viewer and media player";
  extraBuildInputs = [ qt6.qtmultimedia wayland wayland-protocols ];
  extraNativeBuildInputs = [ wayland-scanner ];
}

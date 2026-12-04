{ lib, callPackage, qt6, wayland }:
callPackage ./omarchy-qt-app.nix { } {
  pname = "omaview";
  version = "0.1.2";
  hash = lib.fakeHash;
  description = "Omarchy's picture viewer and media player";
  extraBuildInputs = [ qt6.qtmultimedia wayland ];
}

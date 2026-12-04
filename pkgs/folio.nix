{ lib, callPackage, qt6, libarchive, zlib, glib }:
callPackage ./omarchy-qt-app.nix { } {
  pname = "folio";
  version = "0.8.3";
  hash = lib.fakeHash;
  description = "Omarchy's keyboard-first file manager";
  extraBuildInputs = [ qt6.qtmultimedia libarchive zlib glib ];
}

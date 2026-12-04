{ callPackage, qt6, libarchive, zlib, glib }:
callPackage ./omarchy-qt-app.nix { } {
  pname = "folio";
  version = "0.8.3";
  hash = "sha256-s9ghYddaLW2X5dt4YO2q1OqFlP2zkAeXDSbTLrvnjqw=";
  description = "Omarchy's keyboard-first file manager";
  extraBuildInputs = [ qt6.qtmultimedia libarchive zlib glib ];
}

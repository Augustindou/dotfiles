{ lib, callPackage, kdePackages, libdeflate, wayland, tesseract }:
callPackage ./omarchy-qt-app.nix { } {
  pname = "omasnap";
  version = "1.27.0";
  hash = lib.fakeHash;
  description = "Wayland screenshot and annotation overlay for Hyprland";
  # Runtime tools it shells out to (wl-copy, hyprctl) come from the system profile.
  extraBuildInputs = [ kdePackages.layer-shell-qt libdeflate wayland tesseract ];
}

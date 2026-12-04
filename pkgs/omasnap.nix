{ callPackage, kdePackages, libdeflate, wayland, wayland-scanner, wayland-protocols, tesseract }:
callPackage ./omarchy-qt-app.nix { } {
  pname = "omasnap";
  version = "1.27.0";
  hash = "sha256-filquoTe+UG0OrttEuFKhk8AxXJWe11Ju9olR57BYnA=";
  description = "Wayland screenshot and annotation overlay for Hyprland";
  # Runtime tools it shells out to (wl-copy, hyprctl) come from the system profile.
  extraBuildInputs = [ kdePackages.layer-shell-qt libdeflate wayland tesseract ];
  extraNativeBuildInputs = [ wayland-scanner ];
  # CMakeLists hardcodes Arch's protocol path.
  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail /usr/share/wayland-protocols ${wayland-protocols}/share/wayland-protocols
  '';
}

# Shared builder for Omarchy's small Qt Quick apps (CMake, MIT, github.com/omacom).
# Pinned to a tag: they only change when the tag here is bumped.
#
# To bump: change `version`, then `nix flake prefetch github:omacom/<app>/v<version>`
# gives the new `hash`. Build inputs come from the Arch package dependencies.
{ lib, stdenv, fetchFromGitHub, cmake, ninja, pkg-config, qt6 }:
{ pname, version, hash, extraBuildInputs ? [ ], extraNativeBuildInputs ? [ ], postPatch ? "", description }:
stdenv.mkDerivation {
  inherit pname version;

  src = fetchFromGitHub {
    owner = "omacom";
    repo = pname;
    rev = "v${version}";
    inherit hash;
  };

  inherit postPatch;
  nativeBuildInputs = [ cmake ninja pkg-config qt6.wrapQtAppsHook ] ++ extraNativeBuildInputs;
  buildInputs = with qt6; [ qtbase qtdeclarative qtsvg qtwayland qtimageformats ] ++ extraBuildInputs;

  meta = {
    inherit description;
    homepage = "https://github.com/omacom/${pname}";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = pname;
  };
}

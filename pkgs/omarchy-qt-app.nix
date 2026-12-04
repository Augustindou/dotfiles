# Shared builder for Omarchy's small Qt Quick apps (CMake, MIT, github.com/omacom).
# Pinned to a tag: they only change when the tag here is bumped.
#
# First build: `hash` is lib.fakeHash, so the build fails and prints the real
# hash; paste it in. Build inputs are taken from the Arch package's
# dependencies; add what CMake complains about.
{ lib, stdenv, fetchFromGitHub, cmake, ninja, pkg-config, qt6 }:
{ pname, version, hash, extraBuildInputs ? [ ], description }:
stdenv.mkDerivation {
  inherit pname version;

  src = fetchFromGitHub {
    owner = "omacom";
    repo = pname;
    rev = "v${version}";
    inherit hash;
  };

  nativeBuildInputs = [ cmake ninja pkg-config qt6.wrapQtAppsHook ];
  buildInputs = with qt6; [ qtbase qtdeclarative qtsvg qtwayland qtimageformats ] ++ extraBuildInputs;

  meta = {
    inherit description;
    homepage = "https://github.com/omacom/${pname}";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = pname;
  };
}

# Desktop: built first. No battery, no fingerprint reader.
{ ... }:
{
  imports = [
    ./hardware.nix
    ../../modules/nixos
  ];

  # Set to the release of the installer you used; never change it afterwards.
  system.stateVersion = "26.11";
}

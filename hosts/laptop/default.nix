# Laptop: Framework Laptop 13, AMD Ryzen AI 300 series. Switched over after the desktop.
{ inputs, ... }:
{
  imports = [
    ./hardware.nix
    ../../modules/nixos
    # Check the module name in nixos-hardware's README when installing.
    inputs.nixos-hardware.nixosModules.framework-amd-ai-300-series
  ];

  # Fingerprint for the lock screen and sudo.
  services.fprintd.enable = true;

  # Set to the release of the installer you used; never change it afterwards.
  system.stateVersion = "26.11";
}

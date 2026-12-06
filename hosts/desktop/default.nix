# Desktop: built first. No battery, no fingerprint reader. GPU: AMD RX 6600 XT.
{ ... }:
{
  imports = [
    ./hardware.nix
    ../../modules/nixos
  ];

  # AMD GPU (amdgpu driver): load it early so the TTY and Hyprland get the
  # native resolution from the start. Vulkan comes with hardware.graphics.
  hardware.amdgpu.initrd.enable = true;

  # Set to the release of the installer you used; never change it afterwards.
  system.stateVersion = "26.11";
}

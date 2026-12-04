# PLACEHOLDER. Replace with the output of `nixos-generate-config --show-hardware-config`
# on the desktop. Then add the GPU bits, e.g. for AMD:
#   hardware.graphics.enable = true;   (already on via Hyprland)
#   hardware.cpu.amd.updateMicrocode = true;
# or for NVIDIA see https://wiki.nixos.org/wiki/NVIDIA (and hypr/hosts/desktop.lua envs).
{ ... }:
{
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "btrfs";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/boot";
    fsType = "vfat";
  };
  nixpkgs.hostPlatform = "x86_64-linux";
}

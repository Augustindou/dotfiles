# PLACEHOLDER. Replace with the output of `nixos-generate-config --show-hardware-config`
# on the desktop (the installer's /mnt/etc/nixos/hardware-configuration.nix).
# GPU settings live in default.nix, so they survive that replacement.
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

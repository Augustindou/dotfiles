# Steam is the hub for every game. Non-Steam games are added in Steam with
# "Add a Non-Steam Game":
#   - Factorio 2.0.69: the standalone Linux tarball, extracted to ~/Games/factorio-2.0.69.
#     A native binary; Steam runs it inside its own runtime, so it works on NixOS.
#     Saves stay in that folder, separate from the Steam (latest) version.
#   - BFME All-in-One launcher: Windows exe, force a Proton version in its properties.
#   - Minecraft: the official launcher is not in nixpkgs. TODO: Prism Launcher
#     (pkgs.prismlauncher), or the official one through Proton.
{ pkgs, ... }:
{
  programs.steam = {
    enable = true;
    protontricks.enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  programs.gamemode.enable = true;

  # Run a downloaded Linux binary outside Steam if ever needed.
  environment.systemPackages = [ pkgs.steam-run ];
}

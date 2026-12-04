# The Mac: nix-darwin for the system, Homebrew (managed from here) for GUI apps.
{ user, ... }:
{
  imports = [ ../../modules/darwin ];

  nixpkgs.hostPlatform = "aarch64-darwin"; # Apple Silicon; x86_64-darwin for Intel
  networking.hostName = "mac";

  # Set once at install; see `darwin-rebuild changelog`.
  system.stateVersion = 6;
  system.primaryUser = user;
  users.users.${user}.home = "/Users/${user}";
}

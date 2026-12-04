# Home config for the Mac: shared tools + Mac-only configs.
{ link, ... }:
{
  imports = [ ./common.nix ];

  home.homeDirectory = "/Users/augustindou";

  home.file.".aerospace.toml".source = link "aerospace/aerospace.toml";
  # Whole folder: Karabiner rewrites its file and breaks a single-file symlink.
  xdg.configFile."karabiner".source = link "karabiner";
}

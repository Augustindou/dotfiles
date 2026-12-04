# Home config for the NixOS machines: desktop session, apps, theming.
{ pkgs, inputs, link, ... }:
let
  theme = builtins.fromTOML (builtins.readFile ../../theme/ristretto.toml);
in
{
  imports = [ ./common.nix ];

  home.homeDirectory = "/home/augustindou";

  # Start Hyprland when logging in on TTY1 (no display manager).
  programs.bash.profileExtra = ''
    if uwsm check may-start; then
      exec uwsm start hyprland-uwsm.desktop
    fi
  '';

  xdg.configFile = {
    "hypr".source = link "hypr";
    "quickshell".source = link "quickshell";
    "theme".source = link "theme";
  };

  home.packages = with pkgs; [
    ghostty
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    signal-desktop
    slack
    thunderbird
    spotify
    stremio-linux-shell
    mpv
    libreoffice
    papers
  ];

  # Stopgap notifications until the Quickshell ones (plan step 4.6).
  services.mako = {
    enable = true;
    settings = {
      font = "JetBrainsMono Nerd Font 11";
      background-color = theme.background;
      text-color = theme.foreground;
      border-color = theme.accent;
      border-size = 2;
      border-radius = 8;
      padding = "12";
      margin = "8";
      width = 380;
      default-timeout = 5000;
    };
  };

  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Yaru-red";
      package = pkgs.yaru-theme;
    };
  };
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
  qt = {
    enable = true;
    platformTheme.name = "gtk3";
  };

  home.pointerCursor = {
    enable = true;
    name = "BreezeX-RosePine-Linux";
    package = pkgs.rose-pine-cursor;
    size = 24;
    gtk.enable = true;
    hyprcursor.enable = true;
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "zen-beta.desktop";
      "x-scheme-handler/http" = "zen-beta.desktop";
      "x-scheme-handler/https" = "zen-beta.desktop";
      "application/pdf" = "org.gnome.Papers.desktop";
      "inode/directory" = "folio.desktop";
      "image/png" = "omaview.desktop";
      "image/jpeg" = "omaview.desktop";
      "image/webp" = "omaview.desktop";
      "video/mp4" = "mpv.desktop";
      "video/x-matroska" = "mpv.desktop";
    };
  };
}

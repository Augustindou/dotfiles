# The graphical session: Hyprland + Quickshell, no display manager.
#
# Login: type user + password on the TTY, Hyprland starts from the login shell
# (see programs.bash.profileExtra in modules/home/linux.nix). With full-disk
# encryption you can skip the second password with
#   services.getty.autologinUser = user;
# in the host file; without encryption, don't.
{ pkgs, inputs, user, ... }:
let
  hyprlandPkgs = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    package = hyprlandPkgs.hyprland;
    portalPackage = hyprlandPkgs.xdg-desktop-portal-hyprland;
  };
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # Sets up PAM for the lock screen.
  programs.hyprlock.enable = true;
  # PAM service for the future Quickshell lock screen (step 4.8).
  security.pam.services.quickshell = { };

  security.polkit.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.udisks2.enable = true;
  services.gvfs.enable = true;

  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ user ];
  };

  environment.systemPackages = with pkgs; [
    # Shell and session
    quickshell
    hyprpolkitagent
    hypridle
    hyprsunset
    hyprpicker
    libnotify
    # Used by the shell panels' helper scripts (bin/shell-*)
    qrencode
    jq
    iw
    iputils
    pulseaudio # pactl
    util-linux # rfkill
    wl-clipboard
    cliphist

    # Stopgaps, replaced one by one by Quickshell pieces (plan step 4)
    walker
    mako

    # Media keys
    brightnessctl
    playerctl

    # Omarchy apps, pinned in pkgs/
    folio
    omasnap
    omaview

    # Cursors
    rose-pine-cursor
    rose-pine-hyprcursor
  ];
}

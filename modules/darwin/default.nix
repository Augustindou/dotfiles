{ self, ... }:
{
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [ self.overlays.default ];

  # Touch ID for sudo.
  security.pam.services.sudo_local.touchIdAuth = true;

  # GUI apps and Mac-only tools. `zap` removes anything not listed here.
  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";
    taps = [
      "FelixKratz/formulae" # borders
      "Dimentium/homebrew-autoraise"
    ];
    brews = [
      "borders"
      "autoraise"
    ];
    casks = [
      "nikitabobko/tap/aerospace"
      "karabiner-elements"
      "ghostty"
      "zen"
      "1password"
      "1password-cli"
      "slack"
      "signal"
      "spotify"
    ];
  };

  # TODO: macOS defaults you care about (system.defaults.dock, .finder, NSGlobalDomain…).
}

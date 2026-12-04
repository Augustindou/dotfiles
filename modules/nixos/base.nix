# Everything every Linux machine gets: nix, boot, network, audio, users, fonts.
{ pkgs, self, user, ... }:
{
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" user ];
    substituters = [ "https://hyprland.cachix.org" ];
    trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=" ];
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [ self.overlays.default ];

  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 20;
  };
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  zramSwap.enable = true;
  services.fstrim.enable = true;
  services.fwupd.enable = true;
  hardware.enableRedistributableFirmware = true;

  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };

  time.timeZone = "Europe/Brussels";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    # Dates, units and paper size the Belgian way; UI stays English.
    LC_TIME = "fr_BE.UTF-8";
    LC_MEASUREMENT = "fr_BE.UTF-8";
    LC_PAPER = "fr_BE.UTF-8";
    LC_MONETARY = "fr_BE.UTF-8";
  };
  console.keyMap = "be-latin1";

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    jack.enable = true;
  };
  security.rtkit.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # keyd: Mac-like layers on the Belgian keyboard. Same file as on Omarchy.
  services.keyd.enable = true;
  environment.etc."keyd/default.conf".source = ../../keyd/keyboard.conf;

  # External monitor brightness over DDC/CI.
  hardware.i2c.enable = true;

  users.users.${user} = {
    isNormalUser = true;
    description = "Augustin d'Oultremont";
    extraGroups = [ "wheel" "networkmanager" "video" "input" "i2c" ];
  };

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.caskaydia-mono
    noto-fonts
    noto-fonts-color-emoji
    ia-writer-quattro
  ];

  environment.systemPackages = with pkgs; [
    git
    curl
    wget
    unzip
    file
    usbutils
    pciutils
    ddcutil
    man-pages
  ];
}

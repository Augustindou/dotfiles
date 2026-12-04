{
  description = "Augustin's machines: NixOS desktop + laptop, macOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Upstream Hyprland: the Lua config needs a recent release (0.57+).
    # Not following our nixpkgs, so the Hyprland binary cache hits.
    hyprland.url = "github:hyprwm/Hyprland";

    nixos-hardware.url = "github:NixOS/nixos-hardware";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ self, nixpkgs, home-manager, nix-darwin, ... }:
    let
      user = "augustindou";

      # Everything a module may need, passed as `specialArgs`.
      args = { inherit inputs self user; };

      nixosHost =
        name:
        nixpkgs.lib.nixosSystem {
          specialArgs = args;
          modules = [
            ./hosts/${name}
            home-manager.nixosModules.home-manager
            {
              networking.hostName = name;
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                extraSpecialArgs = args;
                users.${user} = ./modules/home/linux.nix;
              };
            }
          ];
        };
    in
    {
      nixosConfigurations = {
        desktop = nixosHost "desktop";
        laptop = nixosHost "laptop";
      };

      darwinConfigurations.mac = nix-darwin.lib.darwinSystem {
        specialArgs = args;
        modules = [
          ./hosts/mac
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = args;
              users.${user} = ./modules/home/darwin.nix;
            };
          }
        ];
      };

      # Our own packages (Omarchy apps pinned to a revision).
      overlays.default = final: prev: {
        folio = final.callPackage ./pkgs/folio.nix { };
        omasnap = final.callPackage ./pkgs/omasnap.nix { };
        omaview = final.callPackage ./pkgs/omaview.nix { };
      };
    };
}

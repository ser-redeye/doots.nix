{
  description = "A flake for building Hestia";

  inputs = {
    # NixOS 25.05 stable source
    # nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # NixOS 25.05 unstable source, for cutting edge software.
    # NOTE: I currently need latest packages, but later might need to consider
    # moving to a stable release for updates stability.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # home-manager, used for managing user packages & configuration
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }@inputs: {

    nixosConfigurations.hestia = nixpkgs.lib.nixosSystem {
      modules = [
        ./configuration.nix
        home-manager.nixosModules.home-manager {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.redeye = import ./home;
        }
      ];
    };
  };
}

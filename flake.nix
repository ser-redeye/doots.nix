{
  description = "A flake for building Hestia";

  inputs = {
    # NixOS 26.11 stable source
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # NixOS unstable source, for cutting edge software.
    # nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # home-manager, used for managing user packages & configuration
    home-manager = {
      # release - tracks NixOS 26.11 packages
      url = "github:nix-community/home-manager/release-26.11";
      # master - tracks NixOS unstable packages
      # url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    {

      nixosConfigurations.hestia = nixpkgs.lib.nixosSystem {
        modules = [
          ./configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.redeye = import ./home;
          }
        ];
      };

      # `nix fmt`: nixfmt over every .nix file, through treefmt.
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree.override {
        settings.formatter.nixfmt.excludes = [ "hardware-configuration.nix" ];
      };
    };
}

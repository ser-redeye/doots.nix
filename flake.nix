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

    # sops-nix, decrypts secrets on the host
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # The encrypted secrets, in a private repo. `doots-secrets` is an SSH alias.
    secrets = {
      url = "git+ssh://git@doots-secrets/ser-redeye/doots-secrets.nix.git";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      sops-nix,
      secrets,
      ...
    }@inputs:
    {

      nixosConfigurations.hestia = nixpkgs.lib.nixosSystem {
        modules = [
          ./configuration.nix
          sops-nix.nixosModules.sops
          { hestia.secrets.source = secrets; }
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.redeye = import ./home;
          }
        ];
      };

      # `nix flake check` runs these too. The result is cached until something
      # they use changes; `--no-build` skips them.
      checks.x86_64-linux =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        {
          secrets = import ./tests/secrets.nix { inherit pkgs sops-nix; };
        };

      # `nix fmt`: nixfmt over every .nix file, through treefmt.
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree.override {
        settings.formatter.nixfmt.excludes = [ "hardware-configuration.nix" ];
      };
    };
}

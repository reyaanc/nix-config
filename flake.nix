{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      spicetify-nix,
      ...
    }:
    {
      # Shared by every user on every machine; personal is opted into per user so work-only users stay clean
      homeModules = {
        default = ./home/common;
        darwin = ./home/darwin;
        linux = ./home/linux;
        personal.imports = [
          ./home/personal
          spicetify-nix.homeManagerModules.default
        ];
      };

      darwinModules = {
        default = {
          imports = [
            ./hosts/common.nix
            ./hosts/darwin/common.nix
            home-manager.darwinModules.home-manager
          ];
          home-manager.users.reyaan.imports = with self.homeModules; [
            default
            darwin
          ];
          system.configurationRevision = self.rev or self.dirtyRev or null;
        };

        # Personal apps, plus personal home config for reyaan; extra users opt in through homeModules.personal
        personal = {
          imports = [ ./hosts/darwin/personal/apps.nix ];
          home-manager.users.reyaan.imports = [ self.homeModules.personal ];
        };
      };

      darwinConfigurations.personal = nix-darwin.lib.darwinSystem {
        modules = [
          self.darwinModules.default
          self.darwinModules.personal
          ./hosts/darwin/personal
          { home-manager.users.reyaan.rebuild.host = "personal"; }
        ];
      };

      nixosConfigurations.linux = nixpkgs.lib.nixosSystem {
        modules = [
          ./hosts/linux/personal
          home-manager.nixosModules.home-manager
          {
            home-manager.users.reyaan = {
              imports = with self.homeModules; [
                default
                linux
                personal
              ];
              rebuild.host = "linux";
            };
            system.configurationRevision = self.rev or self.dirtyRev or null;
          }
        ];
      };
    };
}

{
  description = "Isala's multi-system Nix configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Darwin (macOS)
    nix-darwin.url = "github:LnL7/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    # The newer launcher dropped the HOMEBREW_ORIGINAL_BREW_FILE export required by Homebrew 7.
    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew/b00218e4aec0e5bf07d61a0bb13f842faa582d7b";
    # Homebrew's cask API metadata updates daily and assumes a recent brew, so
    # this pin has to be bumped whenever a cask starts using a DSL stanza the
    # pinned version doesn't know (e.g. command_wrapper, added in 6.0.13).
    brew-src = {
      url = "github:Homebrew/brew/6.0.17";
      flake = false;
    };
    nix-homebrew.inputs.brew-src.follows = "brew-src";

    # Home Manager
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      nix-homebrew,
      home-manager,
      ...
    }:
    let
      # =============================================
      # Helper function to create Darwin configurations
      # =============================================
      mkDarwinSystem =
        {
          hostname,
          user,
          hostConfig,
          homeConfig,
        }:
        nix-darwin.lib.darwinSystem {
          modules = [
            hostConfig
            nix-homebrew.darwinModules.nix-homebrew
            {
              nix-homebrew = {
                enable = true;
                enableRosetta = true;
                user = user;
                autoMigrate = true;
              };
            }
            home-manager.darwinModules.home-manager
            {
              users.users.${user} = {
                name = user;
                home = "/Users/${user}";
              };
              home-manager.backupFileExtension = "backup";
              home-manager.users.${user} = homeConfig;
            }
            {
              system.configurationRevision = self.rev or self.dirtyRev or null;
            }
          ];
        };

      # =============================================
      # Helper function to create NixOS configurations
      # (For future Ubuntu/Linux servers)
      # =============================================
      mkNixosSystem =
        {
          hostname,
          user,
          hostConfig,
          homeConfig,
        }:
        nixpkgs.lib.nixosSystem {
          modules = [
            hostConfig
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.users.${user} = homeConfig;
            }
          ];
        };

    in
    {
      # =============================================
      # Darwin (macOS) Configurations
      # =============================================

      darwinConfigurations = {
        # M1 Office Computer
        # Usage: darwin-rebuild switch --flake .#m1-wso2
        "m1-wso2" = mkDarwinSystem {
          hostname = "m1-wso2";
          user = "isala";
          hostConfig = ./hosts/darwin/m1-wso2.nix;
          homeConfig = import ./home/isala.nix;
        };

        # M3 Personal Computer
        # Usage: darwin-rebuild switch --flake .#m3-personal
        "m3-personal" = mkDarwinSystem {
          hostname = "m3-personal";
          user = "isala";
          hostConfig = ./hosts/darwin/m3-personal.nix;
          homeConfig = import ./home/isala.nix;
        };
      };

      # =============================================
      # NixOS Configurations (Servers)
      # =============================================

      nixosConfigurations = {
        # Example: Ubuntu server template
        # Usage: nixos-rebuild switch --flake .#server-example
        #
        # "server-example" = mkNixosSystem {
        #   hostname = "server-example";
        #   user = "isala";
        #   hostConfig = ./hosts/nixos/server-example.nix;
        #   homeConfig = import ./home/isala-server.nix;
        # };
      };

      # =============================================
      # Expose packages for convenience
      # =============================================
      packages.aarch64-darwin.secretctl =
        nixpkgs.legacyPackages.aarch64-darwin.callPackage ./pkgs/secretctl.nix
          { };

      packages.aarch64-linux.secretctl =
        nixpkgs.legacyPackages.aarch64-linux.callPackage ./pkgs/secretctl.nix
          { };

      darwinPackages = self.darwinConfigurations."m1-wso2".pkgs;
    };
}

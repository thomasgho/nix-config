{
  description = "Machines and personal environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    betterfox = {
      url = "github:yokoffing/Betterfox";
      flake = false;
    };
    fzf-tab-completion = {
      url = "github:lincheney/fzf-tab-completion";
      flake = false;
    };
    tinted-schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };
  };

  outputs =
    inputs@{ self, nixpkgs, ... }:
    let
      system = "x86_64-linux";
      lib = nixpkgs.lib;
      allow = import ./packages/allow.nix;
      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) allow.unfree;
          permittedInsecurePackages = allow.insecure;
        };
      };

      user = import ./hosts/user.nix;
      defaults = lib.importTOML ./config/defaults.toml;
      theme = import ./theme { inherit lib pkgs; };
      roles = import ./packages {
        inherit
          lib
          pkgs
          inputs
          theme
          user
          ;
      };
      placement = import ./config {
        inherit
          lib
          pkgs
          inputs
          theme
          roles
          defaults
          ;
      };
      args = {
        inherit
          inputs
          user
          defaults
          theme
          roles
          placement
          ;
      };

      # The commit a system or environment was built from, when there is one.
      revision = self.rev or self.dirtyRev or null;

      mkHost =
        name:
        lib.nixosSystem {
          specialArgs = args;
          modules = [
            {
              nixpkgs.pkgs = pkgs;
              networking.hostName = lib.mkDefault name;
              system.configurationRevision = revision;
            }
            (./hosts + "/${name}")
          ];
        };
      remote = import ./modules/remote {
        inherit
          lib
          pkgs
          roles
          placement
          revision
          ;
      };

      treefmt = pkgs.treefmt.withConfig {
        runtimeInputs = with pkgs; [
          nixfmt
          shfmt
          ruff
          stylua
          prettier
        ];
        settings = lib.importTOML ./treefmt.toml;
      };

      tests = import ./tests {
        inherit
          lib
          pkgs
          args
          self
          remote
          treefmt
          ;
      };
    in
    {
      nixosConfigurations = lib.genAttrs [ "blade" "prime" ] mkHost;

      packages.${system} = {
        themes = theme.rendered;
        remote-env = remote.env { };
        remote-env-ai = remote.env {
          groups = [
            "cli"
            "prebuilt"
            "ai"
          ];
          packages = roles.ai;
        };
        remote-env-dev = remote.env { packages = roles.dev; };
        inherit (roles.local)
          theme-cli
          theme-import
          rnvim
          deploy
          plugin-hashes
          nix-installer
          ;

        nvim-test-parts = tests.checks.nvim.parts;
      };

      devShells.${system} = {
        default = pkgs.mkShell {
          packages = with pkgs; [
            sops
            age
            gitleaks
            shellcheck
            ruff
            treefmt
          ];
        };
        infra = pkgs.mkShell {
          packages = with pkgs; [
            terraform
            ansible
            openssh
            uv
          ];
        };
      };

      checks.${system} = tests.checks;
      apps.${system} = tests.apps;

      formatter.${system} = treefmt;
    };
}

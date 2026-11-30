{
  lib,
  pkgs,
  args,
  self,
  remote,
  treefmt,
}:
let
  inherit (args)
    inputs
    roles
    theme
    user
    ;
  app = description: test: {
    type = "app";
    program = lib.getExe test;
    meta = { inherit description; };
  };
in
{
  # `nix flake check`: offline, in the build sandbox.
  checks = {
    static = import ./static {
      inherit
        pkgs
        args
        self
        treefmt
        ;
    };
    shell = import ./shell {
      inherit pkgs;
      env = remote.env { };
      smallerEnv = remote.env { groups = [ "cli" ]; };
    };
    nvim = import ./nvim {
      inherit
        lib
        pkgs
        roles
        theme
        ;
    };
    desktop = import ./desktop { inherit lib pkgs args; };
  };

  # `nix run .#test-NAME`: these need KVM and the network.
  apps = {
    test-install = app "Follow docs/INSTALL.md in a VM and check the installed system" (
      import ./install {
        inherit
          pkgs
          inputs
          roles
          user
          self
          ;
      }
    );
    test-deploy = app "Deploy the remote environment to an AlmaLinux VM and check it" (
      import ./deploy { inherit pkgs roles self; }
    );
    test-lean = app "Install Lean with elan on a NixOS VM, build with lake and check neovim" (
      import ./lean {
        inherit
          lib
          pkgs
          args
          roles
          ;
      }
    );
  };
}

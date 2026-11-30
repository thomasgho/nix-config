{
  lib,
  pkgs,
  args,
  self,
  remote,
  treefmt,
}:
let
  inherit (args) roles theme;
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
}

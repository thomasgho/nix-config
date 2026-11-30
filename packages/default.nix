{
  lib,
  pkgs,
  inputs,
  theme,
  user,
}:
let
  local = import ./local.nix {
    inherit
      lib
      pkgs
      inputs
      theme
      user
      ;
  };
  nvim = import ./nvim.nix { inherit lib pkgs; };
  cli = import ./cli.nix { inherit pkgs local nvim; };
in
{
  inherit local nvim;
  cli = cli.full;
  cliSlim = cli.slim;
  dev = import ./dev.nix { inherit pkgs; };
  desktop = import ./desktop.nix { inherit pkgs local; };
  apps = import ./apps.nix { inherit pkgs; };
  ai = import ./ai.nix { inherit pkgs; };
}

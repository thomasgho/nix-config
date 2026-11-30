{ pkgs, lib }:
let
  names = [ "a" "b" ];
  greet = name: "hello ${name}";
in
{
  packages = map greet names;
  enable = lib.mkDefault true;
  count = 3;
}

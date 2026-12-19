{ lib, placement, ... }:
{
  imports = [ ./files.nix ];

  options.nixcfg = {
    live = lib.mkEnableOption "hand-written configuration as links to the checkout";
    groups = lib.mkOption {
      type = lib.types.listOf (lib.types.enum (builtins.attrNames placement));
      default = [
        "shell"
        "cli"
        "prebuilt"
      ];
      description = "Groups of the placement table (config/default.nix) to place.";
    };
    niriExtra = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Machine-specific niri configuration, such as outputs.";
    };
  };

  config.home.stateVersion = "26.05";
}

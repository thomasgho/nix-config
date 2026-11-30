# What the install test installs as `blade`: the laptop without the graphics
# driver and the application roles. Paths are relative to hosts/blade.
{ lib, user, ... }:
{
  imports = [ ./full.nix ];
  disabledModules = [
    ../../modules/nixos/apps.nix
    ../../modules/nixos/ai.nix
  ];

  nixcfg.nvidia.enable = lib.mkForce false;
  home-manager.users.${user.name}.nixcfg.groups = lib.mkForce [
    "shell"
    "cli"
    "desktop"
  ];

  systemd.services."serial-getty@ttyS0" = {
    enable = true;
    wantedBy = [ "getty.target" ];
  };
}

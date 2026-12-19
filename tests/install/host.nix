# The `blade` configuration used by the install test, with the NVIDIA driver
# and application roles disabled. Paths are relative to hosts/blade.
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

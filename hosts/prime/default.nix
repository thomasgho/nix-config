# prime: desktop PC, AMD Ryzen 5 3600 with a GeForce RTX 2070.
{ user, ... }:
{
  imports = [
    ../../modules/nixos/base.nix
    ../../modules/nixos/home.nix
    ../../modules/nixos/desktop.nix
    ../../modules/nixos/apps.nix
    ../../modules/nixos/ai.nix
    ../../modules/nixos/deploy-key.nix
    ../../modules/nixos/recovery.nix
    ../../modules/nixos/secrets.nix
    ../../modules/nixos/hardware/audio.nix
    ../../modules/nixos/hardware/bluetooth.nix
    ../../modules/nixos/hardware/nvidia.nix
    ./hardware.nix
    ./disko.nix
  ];

  console.keyMap = "us";

  nixcfg.nvidia.enable = true;

  home-manager.users.${user.name}.nixcfg = {
    live = true;
    groups = [
      "shell"
      "cli"
      "desktop"
      "apps"
      "ai"
    ];
    niriExtra = ''
      input {
          keyboard {
              xkb {
                  layout "us,gb,jp"
                  options "grp:alt_shift_toggle"
              }
          }
      }
    '';
  };

  system.stateVersion = "26.05";
}

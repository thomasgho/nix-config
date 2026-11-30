# The laptop: a Razer Blade 14 (2015), Intel i7-4720HQ with a GeForce GTX 970M.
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

  nixcfg.nvidia = {
    enable = true;
    package = "legacy_580";
    open = false;
    prime = {
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  home-manager.users.${user.name}.nixcfg = {
    live = true;
    groups = [
      "shell"
      "cli"
      "desktop"
      "apps"
      "ai"
    ];
  };

  system.stateVersion = "26.05";
}

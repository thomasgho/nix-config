{
  lib,
  user,
  roles,
  ...
}:
{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [ "root" ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;

  time.timeZone = lib.mkDefault "Europe/London";
  i18n.defaultLocale = lib.mkDefault "en_GB.UTF-8";
  console.keyMap = lib.mkDefault "uk";

  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  services.openssh.enable = lib.mkDefault false;

  users.users.${user.name} = {
    isNormalUser = true;
    description = user.description;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };

  hardware.enableRedistributableFirmware = true;
  services.fwupd.enable = true;
  zramSwap.enable = true;

  # Lets binaries built for other distributions run: the interpreters and
  # wheels uv downloads, and project toolchains such as elan and rustup.
  programs.nix-ld.enable = true;

  environment.systemPackages = roles.cli ++ roles.dev;
  environment.shellAliases.rebuild = "sudo nixos-rebuild switch --flake ${user.checkout}";
}

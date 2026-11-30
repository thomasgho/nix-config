{ roles, ... }:
{
  environment.systemPackages = roles.apps;

  programs.firefox.enable = true;
  programs.steam.enable = true;
  programs.obs-studio = {
    enable = true;
    enableVirtualCamera = true;
  };
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };
}

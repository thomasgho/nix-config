{
  pkgs,
  theme,
  roles,
  user,
  ...
}:
{
  programs.niri.enable = true;
  users.users.${user.name}.extraGroups = [
    "video"
    "input"
  ];
  programs.dconf.enable = true;

  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd niri-session";
      user = "greeter";
    };
  };
  # Unlocked by the login password.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.udisks2.enable = true;

  fonts.packages = with pkgs; [
    cascadia-code
    adwaita-fonts
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];
  fonts.fontconfig.defaultFonts = {
    monospace = [ theme.style.font.mono ];
    sansSerif = [ theme.style.font.ui ];
  };

  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  environment.systemPackages = roles.desktop;

  home-manager.users.${user.name}.imports = [ ../home/desktop.nix ];
}

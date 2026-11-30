{ pkgs, local }:
with pkgs;
[
  noctalia
  kitty
  loupe
  local.theme-cli
  xwayland-satellite
  wl-clipboard
  brightnessctl
  playerctl
  libnotify
  xdg-utils
  adwaita-icon-theme
  v4l-utils
]

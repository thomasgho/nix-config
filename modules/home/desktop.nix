{
  lib,
  config,
  defaults,
  theme,
  roles,
  ...
}:
let
  inherit (theme) style;
in
{
  dconf.settings."org/gnome/desktop/interface" = {
    font-name = "${style.font.ui} ${toString style.font.ui_size}";
    monospace-font-name = "${style.font.mono} ${toString style.font.mono_size}";
    cursor-theme = style.cursor.theme;
    cursor-size = style.cursor.size;
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      let
        open = app: types: lib.genAttrs types (_: "${app}.desktop");
      in
      open defaults.browser [
        "text/html"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "application/pdf"
      ]
      // open defaults.text [
        "text/plain"
        "text/markdown"
        "text/csv"
        "text/x-python"
        "text/x-csrc"
        "text/x-c++src"
        "text/x-tex"
        "application/json"
        "application/toml"
        "application/yaml"
        "application/x-shellscript"
        "inode/directory"
      ]
      // open defaults.images [
        "image/png"
        "image/jpeg"
        "image/gif"
        "image/webp"
        "image/svg+xml"
      ]
      // open defaults.video [
        "video/mp4"
        "video/x-matroska"
        "video/webm"
        "audio/mpeg"
        "audio/flac"
      ];
  };

  xdg.dataFile."nixcfg/niri-host.kdl" = lib.mkIf (config.nixcfg.niriExtra != "") {
    text = config.nixcfg.niriExtra;
  };

  # niri and kitty include files through the theme links, so they must exist.
  home.activation.themeInit = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${roles.local.theme-cli}/bin/theme init
  '';
}

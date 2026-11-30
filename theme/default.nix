{ lib, pkgs }:
let
  slots = import ./mapping.nix;
  style = builtins.fromTOML (builtins.readFile ./style.toml);

  palettes = lib.mapAttrs' (
    file: _:
    lib.nameValuePair (lib.removeSuffix ".toml" file) (
      builtins.fromTOML (builtins.readFile (./palettes + "/${file}"))
    )
  ) (lib.filterAttrs (n: _: lib.hasSuffix ".toml" n) (builtins.readDir ./palettes));

  modes = [
    "dark"
    "light"
  ];
  variant = theme: mode: theme.${mode} or theme.dark or theme.light;
  hex = p: name: "#${p.${name}}";
  slotHex = p: map (hex p) slots;
  slotOf = lib.listToAttrs (lib.imap0 (i: name: lib.nameValuePair name i) slots);
  base16Hex = p: lib.genAttrs (lib.unique slots) (hex p);

  kitty =
    p:
    ''
      font_family family="${style.font.mono}"
      font_size ${toString style.font.mono_size}
      foreground ${hex p "base05"}
      background ${hex p "base00"}
      selection_foreground ${hex p "base05"}
      selection_background ${hex p "base02"}
      cursor ${hex p "base05"}
      cursor_text_color ${hex p "base00"}
      url_color ${hex p "base04"}
      active_border_color ${hex p "base0D"}
      inactive_border_color ${hex p "base02"}
      active_tab_foreground ${hex p "base00"}
      active_tab_background ${hex p "base0D"}
      inactive_tab_foreground ${hex p "base04"}
      inactive_tab_background ${hex p "base01"}
      tab_bar_background ${hex p "base01"}
    ''
    + lib.concatImapStrings (i: c: "color${toString (i - 1)} ${c}\n") (slotHex p);

  niri = p: ''
    layout {
        gaps ${toString style.geometry.gap}
        background-color "${hex p "base01"}"
        focus-ring {
            off
        }
        border {
            on
            width ${toString style.geometry.border_width}
            active-color "${hex p "base0D"}"
            inactive-color "${hex p "base02"}"
            urgent-color "${hex p "base08"}"
        }
    }
    overview {
        backdrop-color "${hex p "base00"}"
    }
    cursor {
        xcursor-theme "${style.cursor.theme}"
        xcursor-size ${toString style.cursor.size}
    }
    window-rule {
        geometry-corner-radius ${toString style.geometry.corner_radius}
        clip-to-geometry true
    }
  '';

  noctaliaVariant =
    p:
    let
      s = slotHex p;
      names = [
        "black"
        "red"
        "green"
        "yellow"
        "blue"
        "magenta"
        "cyan"
        "white"
      ];
      take8 =
        off: lib.listToAttrs (lib.imap0 (i: n: lib.nameValuePair n (builtins.elemAt s (off + i))) names);
    in
    {
      primary = hex p "base0D";
      on_primary = hex p "base00";
      secondary = hex p "base0E";
      on_secondary = hex p "base00";
      tertiary = hex p "base0C";
      on_tertiary = hex p "base00";
      error = hex p "base08";
      on_error = hex p "base00";
      surface = hex p "base00";
      on_surface = hex p "base05";
      surface_container = hex p "base01";
      on_surface_variant = hex p "base04";
      outline_variant = hex p "base02";
      shadow = hex p "base00";
      hover = hex p "base02";
      on_hover = hex p "base06";
      terminal = {
        background = hex p "base00";
        foreground = hex p "base05";
        cursor = hex p "base05";
        cursor_text = hex p "base00";
        selection_bg = hex p "base02";
        selection_fg = hex p "base05";
        normal = take8 0;
        bright = take8 8;
      };
    };
  noctaliaPalette = theme: {
    version = 2;
    dark = noctaliaVariant (variant theme "dark");
    light = noctaliaVariant (variant theme "light");
  };

  luaTable =
    attrs: "{ " + lib.concatStringsSep ", " (lib.mapAttrsToList (k: v: "${k} = ${v}") attrs) + " }";
  defaultPalette = variant palettes.${style.default_theme} style.default_mode;

  write = name: text: pkgs.writeText (baseNameOf name) text;
  farm =
    name: files:
    pkgs.linkFarm name (
      lib.mapAttrsToList (n: text: {
        name = n;
        path = write n text;
      }) files
    );
in
{
  inherit
    palettes
    style
    slots
    slotOf
    ;
  names = builtins.attrNames palettes;

  # <name>/<mode>/{kitty.conf,niri.kdl,palette.json}
  rendered = farm "themes" (
    lib.concatMapAttrs (
      name: theme:
      lib.mergeAttrsList (
        map (
          mode:
          let
            p = variant theme mode;
          in
          {
            "${name}/${mode}/kitty.conf" = kitty p;
            "${name}/${mode}/niri.kdl" = niri p;
            "${name}/${mode}/palette.json" = builtins.toJSON {
              inherit name mode;
              base16 = base16Hex p;
              slots = slotHex p;
            };
          }
        ) modes
      )
    ) palettes
  );

  noctalia = {
    palettes = farm "noctalia-palettes" (
      lib.mapAttrs' (
        name: theme: lib.nameValuePair "${name}.json" (builtins.toJSON (noctaliaPalette theme))
      ) palettes
    );
    settings = write "theme.toml" ''
      [theme]
      source = "custom"
      custom_palette = "${style.default_theme}"
      mode = "${style.default_mode}"

      [shell]
      font_family = "${style.font.ui}"
    '';
  };

  nvim = farm "nvim-theme" {
    "lua/nixcfg/theme.lua" = ''
      return {
        slots = ${luaTable (lib.mapAttrs (_: toString) slotOf)},
        hex = ${luaTable (lib.mapAttrs (_: v: ''"${v}"'') (base16Hex defaultPalette))},
      }
    '';
  };
}

# What goes where in $HOME, by group:
#   dir NAME EXTRA        config/NAME at ~/.config/NAME, plus generated files inside it
#   file TARGET SRC       config/SRC at ~/TARGET
#   generated TARGET PATH a store path at ~/TARGET
{
  lib,
  pkgs,
  inputs,
  theme,
  roles,
  defaults,
}:
let
  dir = name: extra: {
    target = ".config/${name}";
    src = name;
    inherit extra;
  };
  file = target: src: {
    inherit target src;
    extra = { };
  };
  generated = target: store: { inherit target store; };

  bash = {
    "defaults.sh" = pkgs.writeText "defaults.sh" ''
      export EDITOR=${defaults.editor} VISUAL=${defaults.editor} PAGER=${defaults.pager}
      export NOTES_VAULT="$HOME/${defaults.notes_vault}"
    '';
    "vendor/git-prompt.sh" = "${pkgs.git}/share/git/contrib/completion/git-prompt.sh";
    "vendor/fzf-bash-completion.sh" = "${inputs.fzf-tab-completion}/bash/fzf-bash-completion.sh";
  };

  yazi = {
    # The bar styles, then yazi's file-type icons with each colour mapped to
    # the nearest palette name, so that they stay distinct.
    "theme.toml" = pkgs.runCommand "yazi-theme.toml" { nativeBuildInputs = [ pkgs.python3 ]; } ''
      cp ${../theme/yazi.toml} $out
      chmod u+w $out
      python3 ${../theme/yazi-icons.py} \
        ${pkgs.yazi-unwrapped.srcs.code_src}/yazi-config/preset/theme-dark.toml >> $out
    '';
  }
  // lib.mapAttrs' (name: plugin: lib.nameValuePair "plugins/${name}.yazi" plugin) ({
    inherit (pkgs.yaziPlugins)
      chmod
      duckdb
      jump-to-char
      ouch
      smart-enter
      toggle-pane
      vcs-files
      ;
  });

  firefoxUserJs = pkgs.concatText "user.js" [
    "${inputs.betterfox}/user.js"
    ./firefox/user-overrides.js
  ];
in
{
  # Shell start-up files for machines managed by Home Manager. Machines using
  # the remote environment keep their own files and receive a shell hook
  # (modules/remote).
  shell = [
    (file ".bashrc" "bash/home/bashrc.bash")
    (file ".profile" "bash/home/profile.sh")
    (file ".bash_profile" "bash/home/bash_profile.bash")
  ];

  cli = [
    (dir "bash" bash)
    (dir "git" { })
    (dir "bat" { })
    (dir "lazygit" { })
    (dir "tmux" { })
    (dir "lsd" { })
    (dir "bottom" { })
    (dir "theme" { })
    (dir "yazi" yazi)
    (dir "nvim" { })
    (generated ".local/share/nvim/site/lua/nixcfg" "${theme.nvim}/lua/nixcfg")
    (generated ".local/share/nvim/site/pack/grammars" "${roles.nvim.grammars}/pack/grammars")
  ];

  # Neovim plugins for targets with immutable configuration. A live target
  # leaves this group out and lets vim.pack install them.
  prebuilt = [
    (generated ".local/share/nvim/site/pack/prebuilt" "${roles.nvim.plugins}/pack/prebuilt")
  ];

  desktop = [
    (dir "kitty" { })
    (dir "niri" { })
    (dir "noctalia" {
      "theme.toml" = theme.noctalia.settings;
      "palettes" = theme.noctalia.palettes;
    })
    (generated ".local/share/theme/rendered" theme.rendered)
  ];

  apps = [
    (generated ".mozilla/firefox/profiles.ini" ./firefox/profiles.ini)
    (generated ".mozilla/firefox/default/user.js" firefoxUserJs)
  ];

  ai = [
    (dir "opencode" { })
  ];
}

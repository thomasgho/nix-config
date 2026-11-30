{
  lib,
  pkgs,
  roles,
  theme,
}:
let
  # What `run` starts neovim on. `run build` builds it outside the sandbox.
  parts = pkgs.linkFarm "nvim-test-parts" {
    plugins = roles.nvim.plugins;
    grammars = roles.nvim.grammars;
    theme = theme.nvim;
    tools = pkgs.buildEnv {
      name = "nvim-test-tools";
      # Without elan: it would offer `lake` and no toolchain behind it.
      paths =
        lib.remove pkgs.elan roles.dev
        ++ (with pkgs; [
          roles.nvim.editor
          git
          ripgrep
          fd
          gh
          lazygit
          yazi
          sqlite
          curl
          uv
          bash
          coreutils
          findutils
          diffutils
          gnused
          gnugrep
          gawk
          util-linux
        ]);
      ignoreCollisions = true;
    };
  };
in
pkgs.runCommand "nvim-check" { passthru = { inherit parts; }; } ''
  mkdir -p repo/config/theme repo/tests
  cp -r ${../../config/nvim} repo/config/nvim
  cp ${../../config/theme/markdown.ini} repo/config/theme/markdown.ini
  cp -r ${./.} repo/tests/nvim
  chmod -R u+w repo
  patchShebangs repo/tests/nvim
  NVIM_TEST_PARTS=${parts} WORK=$PWD/work bash repo/tests/nvim/run all
  touch $out
''

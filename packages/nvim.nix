{ pkgs, lib }:
let
  lock = lib.importJSON ../config/nvim/nvim-pack-lock.json;
  # Written by bin/plugin-hashes.
  hashes = lib.importJSON ./nvim-plugins.json;

  source =
    name: p:
    assert lib.assertMsg (
      (hashes.${name}.rev or null) == p.rev
    ) "no content hash for the plugin ${name} at ${p.rev}: run plugin-hashes";
    pkgs.fetchgit {
      url = p.src;
      inherit (p) rev;
      inherit (hashes.${name}) hash;
    };

  # vim.pack writes help tags when it installs a plugin; do the same here.
  plugin =
    name: p:
    pkgs.runCommand "nvim-plugin-${name}" { nativeBuildInputs = [ pkgs.neovim-unwrapped ]; } ''
      cp -r ${source name p} $out
      chmod -R u+w $out
      if [ -d $out/doc ]; then
        HOME=$TMPDIR nvim -u NONE -i NONE --headless -c "helptags $out/doc" -c q
      fi
    '';

  treesitter = pkgs.vimPlugins.nvim-treesitter;
  parsers = pkgs.vimPlugins.nvim-treesitter-parsers;

  languages = [
    "bash"
    "c"
    "cmake"
    "cpp"
    "diff"
    "dtd"
    "git_config"
    "git_rebase"
    "gitattributes"
    "gitcommit"
    "gitignore"
    "html"
    "javascript"
    "jsdoc"
    "json"
    "json5"
    "kdl"
    "latex"
    "lua"
    "luadoc"
    "luap"
    "markdown"
    "markdown_inline"
    "ninja"
    "nix"
    "printf"
    "python"
    "query"
    "regex"
    "ron"
    "rst"
    "rust"
    "toml"
    "tsx"
    "typescript"
    "vim"
    "vimdoc"
    "xml"
    "yaml"
  ];

  # A language's queries may inherit from others, some of which have no parser.
  withInherited =
    names:
    lib.unique (
      names ++ lib.concatMap (n: withInherited (treesitter.queries.${n}.requires or [ ])) names
    );

  # Libraries that plugins load by name. lean.nvim draws ProofWidgets
  # diagrams with libresvg.
  libraries = pkgs.runCommand "nvim-libraries" { } ''
    install -Dm555 ${pkgs.resvg}/lib/libresvg.so $out/lib/libresvg.so
  '';
in
{
  editor = pkgs.symlinkJoin {
    name = "neovim-${pkgs.neovim-unwrapped.version}";
    paths = [ pkgs.neovim-unwrapped ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = "wrapProgram $out/bin/nvim --prefix LD_LIBRARY_PATH : ${libraries}/lib";
    meta.mainProgram = "nvim";
  };

  plugins = pkgs.linkFarm "nvim-plugins" (
    lib.mapAttrsToList (name: p: {
      name = "pack/prebuilt/opt/${name}";
      path = plugin name p;
    }) lock.plugins
  );

  grammars = pkgs.linkFarm "nvim-grammars" [
    {
      name = "pack/grammars/start/grammars";
      path = pkgs.symlinkJoin {
        name = "nvim-grammars-merged";
        paths = lib.concatMap (
          n: [ treesitter.queries.${n} ] ++ lib.optional (parsers ? ${n}) parsers.${n}
        ) (withInherited languages);
      };
    }
  ];
}

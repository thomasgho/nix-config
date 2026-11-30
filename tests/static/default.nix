{
  pkgs,
  args,
  self,
  treefmt,
}:
let
  inherit (args) theme;
  mode = "${theme.rendered}/${theme.style.default_theme}/${theme.style.default_mode}";
in
pkgs.runCommand "static-checks"
  {
    nativeBuildInputs = with pkgs; [
      treefmt
      shfmt
      shellcheck
      ruff
      niri
      noctalia
      gitleaks
    ];
  }
  ''
    export HOME=$TMPDIR/home
    cp -r ${self} tree
    chmod -R u+w tree
    cd tree

    treefmt --ci
    shfmt -f . | xargs shellcheck
    ruff check --no-cache .

    mkdir -p $HOME/.local/state/theme $HOME/.config/noctalia
    ln -s ${mode} $HOME/.local/state/theme/current
    niri validate -c config/niri/config.kdl

    cp config/noctalia/config.toml ${theme.noctalia.settings} $HOME/.config/noctalia/
    ln -s ${theme.noctalia.palettes} $HOME/.config/noctalia/palettes
    noctalia config validate

    gitleaks detect --no-git --no-banner --source .
    touch $out
  ''

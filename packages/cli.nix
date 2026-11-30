{
  pkgs,
  local,
  nvim,
}:
let
  common = with pkgs; [
    nvim.editor
    git
    delta
    lazygit
    gh
    ripgrep
    fd
    fzf
    bat
    lsd
    zoxide
    tmux
    jq
    tree
    rsync
    curl
    unzip
    file
    less
    bottom
    dust
    hwatch
    rm-improved
    bash-completion
    uv
  ];
in
{
  slim = common ++ [
    (pkgs.yazi.override {
      optionalDeps = with pkgs; [
        jq
        fd
        ripgrep
        fzf
        zoxide
      ];
    })
  ];

  full =
    common
    ++ (with pkgs; [
      yazi
      local.yazi-md-render
      duckdb
      sqlite
      imagemagick
      ouch
      hexyl
      sd
      strace
      wget
      local.rnvim
      local.deploy
      local.plugin-hashes
    ]);
}

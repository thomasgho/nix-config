{ pkgs }:
[
  # The version is pinned here, so Claude Code must not update itself.
  (pkgs.symlinkJoin {
    name = "claude-code";
    paths = [ pkgs.claude-code ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = "wrapProgram $out/bin/claude --set DISABLE_UPDATES 1";
  })
  pkgs.codex
  pkgs.opencode
]

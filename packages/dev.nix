{ pkgs }:
with pkgs;
[
  # language servers
  lua-language-server
  clang-tools
  ruff
  ty
  marksman
  vscode-langservers-extracted
  yaml-language-server
  taplo
  neocmakelsp
  copilot-language-server

  # formatters (clang-format comes with clang-tools, ruff formats Python)
  stylua
  shfmt
  prettier

  # linters
  shellcheck
  markdownlint-cli
  yamllint
  hadolint

  # toolchain managers
  elan

  # debug adapters
  vscode-extensions.vadimcn.vscode-lldb.adapter
  python3Packages.debugpy
]

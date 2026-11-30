# Helpers for the rc.d modules.

# has CMD...: every CMD can be run.
has() {
  local cmd
  for cmd; do
    command -v -- "$cmd" >/dev/null 2>&1 || return 1
  done
}

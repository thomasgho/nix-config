has yazi || return 0

# y [ARG...]: yazi; on exit the shell changes to the directory yazi was in.
y() {
  local tmp cwd
  tmp=$(mktemp -t yazi-cwd.XXXXXX) || return
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd <"$tmp"
  rm -f -- "$tmp"
  if [[ -n $cwd && $cwd != "$PWD" ]]; then
    cd -- "$cwd" || return
  fi
}

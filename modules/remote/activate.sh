#!/usr/bin/env bash
# nix-config-activate: link this environment into $HOME. It touches only its
# own links, and fails without changes if a target is taken.
# Prints `changed` or `unchanged`.
set -euo pipefail

self=@out@
state=${XDG_STATE_HOME:-$HOME/.local/state}/nix-config
current=$state/current
changed=false

log() { printf 'nix-config-activate: %s\n' "$*" >&2; }

die() {
  log "$@"
  exit 1
}

# link TARGET NAME: make NAME a link to TARGET, in one step.
link() {
  if [[ $(readlink "$2" 2>/dev/null) == "$1" ]]; then return 0; fi
  ln -sfn "$1" "$2.new"
  mv -T "$2.new" "$2"
  changed=true
}

# mine PATH: PATH is a link made by an activation.
mine() { [[ -L $1 && $(readlink "$1") == "$current"/* ]]; }

# root STORE_PATH NAME: make NAME a garbage-collection root for STORE_PATH.
root() {
  if [[ $(readlink "$2" 2>/dev/null) == "$1" ]]; then return 0; fi
  "$nix_store" --realise "$1" --add-root "$2" >/dev/null
  changed=true
}

check_free() {
  local target conflicts=0
  for target in "${targets[@]}"; do
    if [[ -e $HOME/$target || -L $HOME/$target ]] && ! mine "$HOME/$target"; then
      log "$HOME/$target exists and is not from this environment"
      conflicts=$((conflicts + 1))
    fi
  done
  ((conflicts == 0)) || die "nothing was changed; move the $conflicts paths above out of the way"
}

# A drop-in where ~/.bashrc loads ~/.bashrc.d, else one marked line in ~/.bashrc.
install_hook() {
  local hook=$current/share/nix-config/hook.bash
  if grep -qs 'bashrc\.d' "$HOME/.bashrc"; then
    mkdir -p "$HOME/.bashrc.d"
    link "$hook" "$HOME/.bashrc.d/50-nix-config.sh"
  elif ! grep -qs '# nix-config$' "$HOME/.bashrc"; then
    printf '[ -r %q ] && . %q # nix-config\n' "$hook" "$hook" >>"$HOME/.bashrc"
    changed=true
  fi
}

main() {
  local target old
  local -a targets=() old_targets=()

  nix_store=$(command -v nix-store || echo /nix/var/nix/profiles/default/bin/nix-store)
  [[ -x $nix_store ]] || die 'nix-store not found'

  mkdir -p "$state"
  exec 9>"$state/lock"
  flock -n 9 || die 'another activation is running'

  mapfile -t targets <"$self/share/nix-config/targets"
  if [[ -r $current/share/nix-config/targets ]]; then
    mapfile -t old_targets <"$current/share/nix-config/targets"
  fi
  check_free

  old=$(readlink "$current" 2>/dev/null || true)
  if [[ -n $old && $old != "$self" ]]; then root "$old" "$state/previous"; fi
  root "$self" "$current"

  for target in "${targets[@]}"; do
    mkdir -p "$(dirname "$HOME/$target")"
    link "$current/share/nix-config/home/$target" "$HOME/$target"
  done
  for target in "${old_targets[@]}"; do
    if [[ " ${targets[*]} " != *" $target "* ]] && mine "$HOME/$target"; then
      rm -- "$HOME/$target"
      changed=true
    fi
  done
  install_hook

  if $changed; then echo changed; else echo unchanged; fi
}

main "$@"

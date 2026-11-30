# shellcheck shell=sh
# Environment for every shell, login or interactive. POSIX sh, no output.

_path_prepend() {
  [ -d "$1" ] || return 0
  case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH=$1${PATH:+:$PATH} ;;
  esac
}

_path_append() {
  [ -d "$1" ] || return 0
  case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH=${PATH:+$PATH:}$1 ;;
  esac
}

_config=${XDG_CONFIG_HOME:-$HOME/.config}/bash
_env=${XDG_STATE_HOME:-$HOME/.local/state}/nix-config/current

if [ -z "${__ETC_PROFILE_NIX_SOURCED-}" ] \
  && [ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
  . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

# PATH: this repository's tools, then the user's own directories, then the
# rest. On NixOS the tools are the system profile, which is already there.
if [ -e /etc/NIXOS ]; then
  _path_append "$HOME/.local/bin"
  _path_append "${CARGO_HOME:-$HOME/.cargo}/bin"
  _path_append "$HOME/.elan/bin"
else
  _path_prepend "$HOME/.elan/bin"
  _path_prepend "${CARGO_HOME:-$HOME/.cargo}/bin"
  _path_prepend "$HOME/.local/bin"
  _path_prepend "$_env/bin"
fi
export PATH

if [ -d "$_env/share" ]; then
  export TERMINFO_DIRS="$_env/share/terminfo:${TERMINFO_DIRS-}"
  export XDG_DATA_DIRS="$_env/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
fi

if [ -r "$_config/defaults.sh" ]; then . "$_config/defaults.sh"; fi
export CMAKE_EXPORT_COMPILE_COMMANDS=ON

# Machine-local environment and secrets; not tracked.
if [ -r "$HOME/.profile.local" ]; then . "$HOME/.profile.local"; fi

unset _config _env
unset -f _path_prepend _path_append

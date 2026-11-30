# shellcheck shell=sh
# Login shells of any kind.
. "${XDG_CONFIG_HOME:-$HOME/.config}/bash/env.sh"
if [ -n "${BASH_VERSION-}" ]; then
  case $- in
    *i*) . "$HOME/.bashrc" ;;
  esac
fi

# Interactive bash. Sourced by ~/.bashrc on managed NixOS machines and by the
# ~/.bashrc.d hook on a remote machine.

BASH_CONFIG_DIR=${BASH_SOURCE[0]%/*}
. "$BASH_CONFIG_DIR/env.sh"
[[ $- == *i* ]] || return 0

. "$BASH_CONFIG_DIR/lib.bash"
for __module in "$BASH_CONFIG_DIR"/rc.d/*.bash; do
  . "$__module"
done
unset __module

# Machine-local settings; not tracked.
if [[ -r ~/.bashrc.local ]]; then . ~/.bashrc.local; fi

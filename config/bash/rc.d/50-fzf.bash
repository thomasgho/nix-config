has fzf || return 0

if has fd; then
  export FZF_DEFAULT_COMMAND='fd --type file --follow --hidden --exclude .git --color=always'
  export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
fi
export FZF_DEFAULT_OPTS='--ansi --scheme=history --color=16'

# Ctrl+R history, Ctrl+T files, Alt+C directories.
eval "$(fzf --bash)"

# Tab completes through fzf.
if [[ -r $BASH_CONFIG_DIR/vendor/fzf-bash-completion.sh ]]; then
  export FZF_COMPLETION_AUTO_COMMON_PREFIX=true
  . "$BASH_CONFIG_DIR/vendor/fzf-bash-completion.sh"
  bind -x '"\t": fzf_bash_completion'
fi

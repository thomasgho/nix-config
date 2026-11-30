# Prompt: user@host:dir (branch)$

if [[ -r $BASH_CONFIG_DIR/vendor/git-prompt.sh ]]; then
  . "$BASH_CONFIG_DIR/vendor/git-prompt.sh"
else
  __git_ps1() { :; }
fi

if [[ $TERM == dumb ]]; then
  PS1='\u@\h:\w$(__git_ps1 " (%s)")\$ '
else
  PS1='\[\e[1;32m\]\u@\h\[\e[0m\]:\[\e[1;34m\]\w\[\e[0;32m\]$(__git_ps1 " (%s)")\[\e[0m\]\$ '
fi

# Window title.
case $TERM in
  xterm* | tmux*) PS1='\[\e]0;\u@\h: \w\a\]'"$PS1" ;;
esac

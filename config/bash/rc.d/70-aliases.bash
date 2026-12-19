# Shortcuts are aliases under names nothing else uses. A name that already
# is a command is taken over with at_prompt instead, so scripts, completion
# functions and sourced files keep the real command.

# at_prompt NAME CMD [ARG...]: typed at the prompt, NAME runs CMD ARG...
at_prompt() {
  local name=$1
  shift
  has "$1" || return 0
  unalias "$name" 2>/dev/null || true
  eval "$name() {
    if ((\${#FUNCNAME[@]} == 1)); then ${*@Q} \"\$@\"; else command $name \"\$@\"; fi
  }"
}

at_prompt cd z
at_prompt ls lsd
at_prompt cat bat
at_prompt less bat
at_prompt grep rg
at_prompt rm rip
at_prompt du dust
at_prompt watch hwatch --border -c -N -d -n 1
at_prompt tree tree -CAhF --dirsfirst
at_prompt diff diff --color=auto
# kitten ssh provides a working terminal on machines without kitty's terminfo.
[[ $TERM == xterm-kitty ]] && at_prompt ssh kitten ssh
unset -f at_prompt

alias home='cd ~'
alias cd..='cd ..'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

alias ll='ls -alF'
alias la='ls -A'
alias l='ls -F'
alias c='clear && ls'
alias treed='tree -d'

alias mx='chmod a+x'
alias 000='chmod -R 000'
alias 644='chmod -R 644'
alias 666='chmod -R 666'
alias 755='chmod -R 755'
alias 777='chmod -R 777'

alias s='git status'
alias nv='nvim'
alias lg='lazygit'
alias open='xdg-open'

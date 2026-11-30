shopt -s checkwinsize globstar cmdhist histappend

HISTCONTROL=ignoreboth:erasedups
HISTSIZE=50000
HISTFILESIZE=100000
HISTTIMEFORMAT='%F %T  '

# Write each command to the history file as it is run.
[[ ${PROMPT_COMMAND[*]-} == *'history -a'* ]] || PROMPT_COMMAND+=('history -a')

# bash-completion, unless the system bashrc has already loaded it.
[[ -z ${BASH_COMPLETION_VERSINFO-} ]] || return 0

IFS=: read -r -a __dirs <<<"${XDG_DATA_DIRS-}"
for __dir in "${__dirs[@]}"; do
  if [[ -r $__dir/bash-completion/bash_completion ]]; then
    . "$__dir/bash-completion/bash_completion"
    break
  fi
done
unset __dirs __dir

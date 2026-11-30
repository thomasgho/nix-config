# mkdirg DIR: create DIR and change to it.
mkdirg() {
  if (($# != 1)); then
    printf 'usage: mkdirg DIR\n' >&2
    return 2
  fi
  mkdir -p -- "$1" || return
  cd -- "$1" || return
}

# cpg SRC... DEST: copy, then change to DEST if it is a directory.
cpg() {
  if (($# < 2)); then
    printf 'usage: cpg SRC... DEST\n' >&2
    return 2
  fi
  cp "$@" || return
  if [[ -d ${!#} ]]; then cd -- "${!#}" || return; fi
}

# mvg SRC... DEST: move, then change to DEST if it is a directory.
mvg() {
  if (($# < 2)); then
    printf 'usage: mvg SRC... DEST\n' >&2
    return 2
  fi
  mv "$@" || return
  if [[ -d ${!#} ]]; then cd -- "${!#}" || return; fi
}

# cpp SRC... DEST: copy with a progress bar.
cpp() {
  if (($# < 2)); then
    printf 'usage: cpp SRC... DEST\n' >&2
    return 2
  fi
  rsync -ah --info=progress2 -- "$@"
}

# venv: activate the project's Python environment (.venv, as uv creates it).
venv() {
  if [[ ! -r .venv/bin/activate ]]; then
    printf 'venv: no .venv in %s\n' "$PWD" >&2
    return 1
  fi
  . .venv/bin/activate
}

# alert: desktop notification with the command that just ended: make; alert
alert() {
  local status=$? last
  last=$(HISTTIMEFORMAT='' history 1)
  last=${last#*[0-9]  }
  last=${last%alert}
  while [[ $last == *[\;\&\|\ ] ]]; do last=${last%?}; done
  notify-send --urgency=low "$last" "exit status $status"
}

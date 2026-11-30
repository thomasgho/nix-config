# Keys

niri binds everything to `Super`, kitty keeps its default `Ctrl+Shift`, and neovim's leader is `Space` ([nvim.md](nvim.md)).

## niri

`Super+Shift+/` shows the full list.

| Keys                  | Action                                              |
| --------------------- | --------------------------------------------------- |
| `Super+T` / `B` / `E` | terminal / browser / file manager                   |
| `Super+Space`         | launcher                                            |
| `Super+S`             | control centre                                      |
| `Super+Alt+L`         | lock                                                |
| `Super+Q`             | close window                                        |
| `Super+O`             | overview                                            |
| `Super+H J K L`       | focus left / down / up / right                      |
| `Super+Ctrl+H J K L`  | move the column or window                           |
| `Super+Shift+H J K L` | focus another monitor                               |
| `Super+U` / `I`       | workspace down / up (`Ctrl` moves the column there) |
| `Super+1..9`          | workspace by number (`Ctrl` moves the column there) |
| `Super+R` / `F` / `C` | cycle width / maximise column / centre column       |
| `Super+Shift+F`       | fullscreen                                          |
| `Super+-` / `=`       | narrower / wider                                    |
| `Super+V`             | toggle floating                                     |
| `Super+W`             | tabbed column                                       |
| `Print`               | screenshot (`Ctrl` screen, `Alt` window)            |
| `Alt+Shift`           | next keyboard layout                                |
| `Super+Shift+E`       | leave niri                                          |

## yazi

On top of the defaults:

| Keys          | Action                       |
| ------------- | ---------------------------- |
| `Enter`       | enter directory or open file |
| `f`           | jump to a character          |
| `t`           | new tab here                 |
| `c m`         | chmod                        |
| `g s`         | files changed in git         |
| `Alt+p` / `M` | hide / maximise the preview  |

## Shell

fzf: `Tab` completes, `Ctrl+R` searches history, `Ctrl+T` inserts a file name, `Alt+C` changes directory.

At an interactive prompt these names run something else. Scripts and completion still get the real command, and so do `command ls` and `sudo ls`.

| Typed   | Runs                               |
| ------- | ---------------------------------- |
| `cd`    | `z` (zoxide)                       |
| `ls`    | `lsd`                              |
| `cat`   | `bat`                              |
| `less`  | `bat`                              |
| `grep`  | `rg`                               |
| `rm`    | `rip` (moves files to a graveyard) |
| `du`    | `dust`                             |
| `watch` | `hwatch`                           |
| `tree`  | `tree` with colour and sizes       |
| `diff`  | `diff` with colour                 |
| `ssh`   | `kitten ssh`, inside kitty         |

Aliases and functions, from `config/bash/rc.d/70-aliases.bash` and `80-functions.bash`:

| Shortcut | Does |
| --- | --- |
| `ll` / `la` / `l` | long / all / plain listing |
| `..` `...` `....` | up one, two, three directories |
| `y` | yazi; on exit the shell is in the directory yazi was in |
| `nv` `lg` `s` | neovim, lazygit, `git status` |
| `mx`, `644`, `755` and so on | `chmod a+x`, `chmod -R 644`, ... |
| `mkdirg DIR` | make a directory and change to it |
| `cpg` / `mvg SRC... DEST` | copy or move, then change to `DEST` |
| `cpp SRC... DEST` | copy with a progress bar |
| `venv` | activate `./.venv` |
| `alert` | notify when the command before it ends: `make; alert` |
| `rebuild` | `sudo nixos-rebuild switch --flake ~/nix-config` |

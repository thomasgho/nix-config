# Keyboard shortcuts

This page collects the shortcuts that are easiest to forget. `Super` is the desktop modifier, kitty uses its usual `Ctrl+Shift` shortcuts, and Neovim uses `Space` as its leader. The live Neovim mappings are also available through `<leader>?` for the current buffer and `<leader>sk` for all mappings.

## Desktop (niri)

`Super+Shift+/` opens niri's full shortcut list.

| Keys                  | Action                                                     |
| --------------------- | ---------------------------------------------------------- |
| `Super+T` / `B` / `E` | Open terminal / browser / file manager                     |
| `Super+Space`         | Open launcher                                              |
| `Super+S`             | Open control centre                                        |
| `Super+Alt+L`         | Lock screen                                                |
| `Super+Q`             | Close window                                               |
| `Super+O`             | Show overview                                              |
| `Super+H J K L`       | Focus left / down / up / right                             |
| `Super+Ctrl+H J K L`  | Move column or window                                      |
| `Super+Shift+H J K L` | Focus another monitor                                      |
| `Super+U` / `I`       | Move to workspace down / up (`Ctrl` moves the column too)  |
| `Super+1..9`          | Switch to numbered workspace (`Ctrl` moves the column too) |
| `Super+R` / `F` / `C` | Cycle width / maximise column / centre column              |
| `Super+Shift+F`       | Toggle fullscreen                                          |
| `Super+-` / `=`       | Make column narrower / wider                               |
| `Super+V`             | Toggle floating window                                     |
| `Super+W`             | Toggle tabbed column                                       |
| `Print`               | Screenshot (`Ctrl` for screen, `Alt` for window)           |
| `Alt+Shift`           | Switch keyboard layout                                     |
| `Super+Shift+E`       | Exit niri                                                  |

## Neovim

The leader is `Space`; the local leader is `\`. Most mappings are grouped by purpose, and which-key displays the available choices after a prefix.

| Keys                                       | Action                                      |
| ------------------------------------------ | ------------------------------------------- |
| `<leader><space>`                          | Find project files                          |
| `<leader>/`                                | Search text in the project                  |
| `<leader>,`                                | Choose an open buffer                       |
| `<leader>e`                                | Open yazi                                   |
| `<leader>h`                                | Open the Harpoon file list                  |
| `<leader>p`                                | Browse yank history                         |
| `s`                                        | Jump to text with Flash                     |
| `gs`                                       | Surround text                               |
| `gd` / `gr` / `K`                          | Definition / references / hover information |
| `<leader>ca` / `<leader>rn` / `<leader>cs` | Code action / rename / outline              |
| `<S-h>` / `<S-l>`                          | Previous / next buffer                      |
| `<C-/>`                                    | Toggle terminal                             |
| `<leader>?`                                | Show mappings for the current buffer        |
| `<leader>sk`                               | Search all mappings                         |

### Lean

| Keys        | Action                                                   |
| ----------- | -------------------------------------------------------- |
| `\i`        | Toggle the infoview                                      |
| `\<Tab>`    | Focus the infoview                                       |
| `\s`        | Accept the first suggested `Try this`                    |
| `\x` / `\c` | Pin the infoview / clear pins                            |
| `\r`        | Restart the server for the current file                  |
| `\\`        | Show the abbreviation for the character under the cursor |

`:LeanAbbreviations` searches Unicode abbreviations and `:Loogle` searches Mathlib by type.

## Yazi

| Keys          | Action                       |
| ------------- | ---------------------------- |
| `Enter`       | Enter directory or open file |
| `f`           | Jump to a character          |
| `t`           | Open a tab here              |
| `c m`         | Change permissions           |
| `g s`         | Show files changed in Git    |
| `Alt+p` / `M` | Hide / maximise the preview  |

## Shell

fzf uses `Tab` for completion, `Ctrl+R` for history search, `Ctrl+T` to insert a file name, and `Alt+C` to change directory.

At an interactive prompt, these command names use the listed replacement. Scripts and completions still resolve the real command; `command ls` and `sudo ls` do as well.

| Typed          | Runs                               |
| -------------- | ---------------------------------- |
| `cd`           | `z` (zoxide)                       |
| `ls`           | `lsd`                              |
| `cat` / `less` | `bat`                              |
| `grep`         | `rg`                               |
| `rm`           | `rip` (moves files to a graveyard) |
| `du`           | `dust`                             |
| `watch`        | `hwatch`                           |
| `tree`         | `tree` with colour and sizes       |
| `diff`         | `diff` with colour                 |
| `ssh`          | `kitten ssh` inside kitty          |

Aliases and functions from `config/bash/rc.d/70-aliases.bash` and `80-functions.bash`:

| Shortcut                  | Action                                                         |
| ------------------------- | -------------------------------------------------------------- |
| `ll` / `la` / `l`         | Long / all / plain listing                                     |
| `..` / `...` / `....`     | Move up one / two / three directories                          |
| `y`                       | Open yazi and return to its final directory                    |
| `nv` / `lg` / `s`         | Open Neovim / lazygit / show Git status                        |
| `mx`, `644`, `755`, etc.  | Apply the corresponding `chmod` mode                           |
| `mkdirg DIR`              | Create `DIR` and change into it                                |
| `cpg` / `mvg SRC... DEST` | Copy or move, then change to `DEST`                            |
| `cpp SRC... DEST`         | Copy with a progress bar                                       |
| `venv`                    | Activate `./.venv`                                             |
| `alert`                   | Notify when the preceding command finishes, e.g. `make; alert` |
| `rebuild`                 | Run `sudo nixos-rebuild switch --flake ~/nix-config`           |

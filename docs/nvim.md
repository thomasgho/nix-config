# Neovim

Neovim 0.12 without a distribution. Plugins are managed by the built-in `vim.pack` and pinned in `nvim-pack-lock.json`. Each file in `lua/features/` sets up one area (its plugins, options and keys) and can be deleted without breaking the others. A feature whose program isn't installed (`yazi`, `lake`, `claude`, a language server) is skipped.

## Plugins

- add: put it in a feature's `pack.add` and restart
- update: `:lua vim.pack.update()`, look through the changes, `:write` to confirm
- remove: delete it from the feature, then `:lua vim.pack.del({ "name" })`

After any of these, run `plugin-hashes` and commit the lock file together with `packages/nvim-plugins.json`. The build for remote VMs fetches plugins by those hashes and fails if one is missing.

## Keys

Leader is `Space`, local leader is `\`. which-key shows what follows a prefix. `<leader>?` lists the keys of the current buffer and `<leader>sk` searches all of them.

```
<leader><space>   files               gd  gr  K     definition, references, hover
<leader>/         grep                <leader>ca    code action
<leader>,         buffers             <leader>rn    rename
<leader>e         yazi                <leader>cs    outline
<leader>h         harpoon             s             jump (flash)
<leader>p         yank history        gs            surround
<C-/>             terminal            <S-h> <S-l>   previous / next buffer
```

## Lean

Needs a toolchain from elan: `elan default stable` for files outside a project; a project's own is downloaded when it is first opened. The infoview opens beside the file.

| Key |  |
| --- | --- |
| `\i` | toggle the infoview |
| `\<Tab>` | jump into the infoview; `K` or a click there expands a term |
| `\s` | accept the first "Try this" |
| `\x` / `\c` | pin the infoview here / clear the pins |
| `\r` | restart the server for this file |
| `\\` | show how to type the character under the cursor |
| `K` | hover; in its window, `K` on a term shows its type, `gd` its definition |

Abbreviations such as `\alpha` or `\to` expand on a space, `Tab`, `Enter` or a closing bracket, and `:LeanAbbreviations` searches them. `:Loogle` searches Mathlib by type. Under kitty the infoview draws ProofWidgets images and SVG diagrams.

## Other notes

- Python debugging and tests go through uv and the project's environment.
- `rust-analyzer` comes from the project's Rust toolchain, not from this repo.
- Copilot needs `:LspCopilotSignIn` once.
- The notes vault is `$NOTES_VAULT`. Without it the vault and task-board keys aren't defined.
- Colours are the terminal's palette, not 24-bit, so floating windows are opaque.
- Over SSH or under `rnvim`, `"+y` copies to the local clipboard. A plain yank stays remote.
- `:checkhealth` on a remote VM says every plugin is missing from `vim.pack`. That's expected; they come from the Nix build there.

## Tests

`nix flake check` runs them. `tests/nvim/run` runs one at a time against the working tree: `prebuilt` and `smoke`, plus `live` (needs the network) and `lean` (needs an elan toolchain).

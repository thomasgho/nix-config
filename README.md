# nix-config

My NixOS configuration: niri, kitty and neovim on one colour palette, with Lean, Zotero and a notes vault built into the editor. The terminal part also builds on its own, and `deploy` installs it on remote VMs.

## Usage

```sh
rebuild               # sudo nixos-rebuild switch --flake ~/nix-config
nix flake update      # then rebuild
theme set gruvbox     # theme list, theme mode light|dark
deploy user@host      # see deploy/README.md
rnvim user@host       # local neovim UI attached to a neovim on the host
nix fmt
```

Packages are listed by role in `packages/`. Program configs are in `config/<program>/` and symlinked from the checkout, so editing one needs no rebuild.

To undo a rebuild, run `sudo nixos-rebuild switch --rollback` or pick an older generation in the boot menu. If a config edit stops the desktop from starting, boot the `recovery` entry: it uses the configs from the last rebuild instead of the checkout.

`git config core.hooksPath .githooks` turns on the pre-push hook (gitleaks and the static checks).

## Layout

```
hosts/      per-machine config; user.nix has the account name
modules/    nixos/, home/, and remote/ for the VM environment
packages/   package lists: cli, dev, desktop, apps, ai
config/     program configs; default.nix maps them into $HOME
theme/      palettes, and what renders them for each program
bin/        theme, theme-import, rnvim, deploy, plugin-hashes
deploy/     Ansible role and Terraform module
tests/
```

Not in the repo: `~/.gitconfig.local`, `~/.profile.local`, `~/.bashrc.local`, and the secrets in `~/.config/sops/`.

## Tests

```sh
nix flake check           # everything offline: lint, shell, neovim, a desktop VM
nix run .#test-install    # docs/INSTALL.md, step by step, in a VM
nix run .#test-deploy     # deploy to an AlmaLinux VM
nix run .#test-lean       # elan, lake and neovim on a NixOS VM
```

Each test is a directory under `tests/`, listed in `tests/default.nix`. `tests/nvim/run` runs the neovim checks one at a time.

## Docs

- [docs/INSTALL.md](docs/INSTALL.md)
- [docs/SECRETS.md](docs/SECRETS.md)
- [docs/KEYS.md](docs/KEYS.md)
- [docs/nvim.md](docs/nvim.md)
- [deploy/README.md](deploy/README.md)

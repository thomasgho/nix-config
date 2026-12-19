# Secrets

sops-nix with an age key. The encrypted file is kept outside the repo, at `~/.config/sops/secrets.yaml`, and is decrypted into `/run` at boot. Secrets are optional and enabled per machine through `nixcfg.secrets.file`.

`nix develop` has `sops` and `age-keygen`. Create the key, then the file (sops opens an editor and encrypts on save):

```sh
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
sops --age "$(age-keygen -y ~/.config/sops/age/keys.txt)" ~/.config/sops/secrets.yaml
```

Both of these entries have to be there:

```yaml
profile-local: |
  export CLAUDE_CODE_OAUTH_TOKEN=...
opencode-providers: |
  { "provider": { ... } }
```

`profile-local` ends up as `~/.profile.local`, which every shell sources. `opencode-providers` ends up as the file `$OPENCODE_CONFIG` points to; use `{}` if there are none.

Set the path in the machine's configuration under `hosts/<name>/default.nix` and rebuild:

```nix
nixcfg.secrets.file = "/home/${user.name}/.config/sops/secrets.yaml";
```

To change a secret later: `sops ~/.config/sops/secrets.yaml`, then rebuild.

Keep a backup of `keys.txt` and `secrets.yaml` off the machine. `deploy` never sends secrets to a remote machine.

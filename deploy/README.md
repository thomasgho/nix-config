# deploy

Installs the shared terminal environment on a remote machine with SSH access and root privileges for initial setup.

```sh
deploy almalinux@10.0.0.12                   # tools and their config
deploy almalinux@10.0.0.12 remote-env-dev    # plus language servers, formatters, linters
deploy almalinux@10.0.0.12 remote-env-ai     # plus claude, codex, opencode
```

It builds the environment locally, installs Nix on the remote machine if needed, adds the deploying machine's signing key to the remote machine's trusted keys, then copies the result over SSH and activates it (symlinks in `$HOME` and a shell hook). Only the Nix install and the key need root. Later runs copy just what changed.

- The host's key has to be in `known_hosts` already. Unknown host keys are refused.
- Activation only touches its own symlinks. If a path is already taken, say `~/.config/git`, it names it and stops.
- To go back one version, run `~/.local/state/nix-config/previous/bin/nix-config-activate` on the remote machine.

## Ansible

Add `deploy/ansible/roles` to `roles_path` and assign the role to the machines that need the terminal environment:

```yaml
- hosts: loginnode
  roles:
    - nix_config_env
```

The role runs `deploy` on the control machine and builds once per play. User, address, port, key file and `ansible_ssh_common_args` come from the inventory. An SSH option with a space in it doesn't survive that, so put those in `~/.ssh/config`.

## Host keys

A new VM's host key can't be verified on first connect. `terraform/host-key` generates the key before the VM exists:

```hcl
module "host_key" {
  source = "path/to/nix-config/deploy/terraform/host-key"
}
```

Merge `module.host_key.cloud_config` into the VM's cloud-config and write `"<address> ${module.host_key.public_key}"` to `known_hosts`.

`nix develop .#infra` has Terraform, Ansible and uv at the versions pinned in `flake.lock`.

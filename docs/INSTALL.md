# Install

This wipes the disk. Push the repo to a git host first so the installer can clone it.

1. Boot the NixOS minimal ISO (`nmtui` for Wi-Fi). It starts with a US keyboard layout, so switch before typing any passwords:

   ```sh
   sudo loadkeys uk
   ```

2. Clone the repo:

   ```sh
   git clone <url> nix-config
   cd nix-config
   ```

3. Check the disk name with `lsblk -o NAME,SIZE,MODEL,TRAN`. `hosts/blade/disko.nix` assumes `/dev/sda`; edit it if the internal disk is called something else.

4. Generate the hardware config:

   ```sh
   nixos-generate-config --no-filesystems --show-hardware-config > hosts/blade/hardware.nix
   ```

5. Partition, encrypt and mount. disko names the disk and waits for `yes`, then asks for the disk passphrase twice.

   ```sh
   sudo nix --experimental-features "nix-command flakes" run --inputs-from . disko -- \
     --mode destroy,format,mount --flake .#blade
   ```

6. Install, then set the user's password:

   ```sh
   sudo nixos-install --flake .#blade --no-root-passwd
   sudo nixos-enter --root /mnt -c 'passwd thomas'
   ```

7. Copy the checkout into the new home directory. The configs are symlinks into it.

   ```sh
   sudo cp -r . /mnt/home/thomas/nix-config
   sudo nixos-enter --root /mnt -c 'chown -R thomas:users /home/thomas/nix-config'
   ```

8. `reboot` and pull the USB stick.

`nix run .#test-install` runs these steps in a VM.

## After the first boot

- `nmtui` for Wi-Fi
- commit the new `hosts/blade/hardware.nix`
- `git -C ~/nix-config config core.hooksPath .githooks`
- git name and email go in `~/.gitconfig.local`
- set up secrets, see [SECRETS.md](SECRETS.md)
- start neovim once while online so it can fetch its plugins
- `elan default stable` for a Lean toolchain outside projects
- `nvidia-smi` should list the GPU; `nvidia-offload <program>` runs something on it

## Another machine

Copy `hosts/blade` to `hosts/<name>` and add `<name>` to `nixosConfigurations` in `flake.nix`. In its `default.nix`, drop the modules it doesn't need: a headless machine only imports `base.nix` and `home.nix`, and the `nixcfg.nvidia` settings are for this laptop's GPU. The account name and checkout path are in `hosts/user.nix`.

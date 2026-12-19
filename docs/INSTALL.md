# Install

The installation commands use `blade` as an example machine. For other machines, substitute the corresponding name under `hosts/` and check the hardware and disk configuration. Installation wipes the selected disk. The repository must be accessible from the installer.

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
- On machines with the NVIDIA driver, `nvidia-smi` lists the GPU. With PRIME offload enabled, `nvidia-offload <program>` runs a program on it.

## Adding a machine

Each machine has a directory under `hosts/` and an entry in `nixosConfigurations` in `flake.nix`. `hosts/blade` is a starting point for a new machine. The imports in `default.nix` depend on the machine's roles and hardware. A headless machine can use just the `base.nix` and `home.nix` shared modules. Disk layout, generated hardware configuration and `nixcfg.nvidia` settings depend on the individual machine.

The shared account name and checkout path are in `hosts/user.nix`.

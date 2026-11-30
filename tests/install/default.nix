{
  pkgs,
  inputs,
  roles,
  user,
  self,
}:
let
  # The minimal installer of the pinned nixpkgs, compressed lightly to build fast.
  installer =
    (inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
        { isoImage.squashfsCompression = "zstd -Xcompression-level 3"; }
      ];
    }).config.system.build.isoImage;
in
roles.local.script {
  name = "test-install";
  src = ./run.py;
  python = pkgs.python3.withPackages (p: [ p.pexpect ]);
  runtimeInputs = with pkgs; [
    qemu_kvm
    git
    libarchive
    tesseract
  ];
  env = {
    INSTALL_SOURCE = self;
    INSTALL_ISO = "${installer}/iso/${installer.isoName}";
    INSTALL_USER = user.name;
    OVMF_CODE = "${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
    OVMF_VARS = "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";
  };
}

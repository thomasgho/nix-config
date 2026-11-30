{
  pkgs,
  roles,
  self,
}:
let
  # The image the cloud provides, pinned by hash.
  image = pkgs.fetchurl {
    url = "https://vault.almalinux.org/9.6/cloud/x86_64/images/AlmaLinux-9-GenericCloud-9.6-20250522.x86_64.qcow2";
    hash = "sha256-sIzV23m/MoYEEvWDfox7jflEfgMjduPGIoQLMarya8Y=";
  };
in
roles.local.script {
  name = "test-deploy";
  src = ./run;
  runtimeInputs = with pkgs; [
    qemu_kvm
    cdrkit
    coreutils
    gnused
    gnugrep
    ansible
    roles.local.deploy
  ];
  env = {
    ANSIBLE_ROLES = "${../../deploy/ansible/roles}";
    NIX_CONFIG_FLAKE = "path:${self}";
    ALMA_IMAGE = image;
    OVMF_CODE = "${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
    OVMF_VARS = "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";
  };
}

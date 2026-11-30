{
  lib,
  pkgs,
  args,
}:
let
  # A CPython as uv downloads it, to show that such a binary runs on NixOS.
  uvPython = pkgs.fetchurl {
    name = "cpython-3.13.18-linux-x86_64-gnu.tar.gz";
    url = "https://github.com/astral-sh/python-build-standalone/releases/download/20261026/cpython-3.13.18%2B20261026-x86_64-unknown-linux-gnu-install_only_stripped.tar.gz";
    hash = "sha256-3xX+YNP/Vb+dzyWCS1VydWu4gW/5OGWic9MwHXBmqLc=";
  };
  # An age key and a secrets file encrypted for it.
  secrets =
    pkgs.runCommand "test-secrets"
      {
        nativeBuildInputs = [
          pkgs.age
          pkgs.sops
        ];
      }
      ''
        mkdir $out
        age-keygen -o $out/key.txt
        cat > secrets.yaml <<EOF
        profile-local: |
          export TEST_TOKEN=from-sops
        opencode-providers: |
          {}
        EOF
        sops encrypt --age "$(age-keygen -y $out/key.txt)" secrets.yaml > $out/secrets.yaml
      '';
  sshKeys = import "${args.inputs.nixpkgs}/nixos/tests/ssh-keys.nix" pkgs;
  user = {
    name = "alice";
    description = "Alice";
    checkout = "/home/alice/nix-config";
  };
  common = {
    users.users.alice.uid = 1000;
    networking.networkmanager.enable = lib.mkForce false;
    services.fwupd.enable = lib.mkForce false;
  };
in
pkgs.testers.runNixOSTest {
  name = "desktop";
  skipTypeCheck = true;
  extraPythonPackages = p: [ p.pillow ];
  node.specialArgs = args // {
    inherit user;
    roles = args.roles // {
      dev = [ ];
    };
  };

  nodes.desk = { pkgs, ... }: {
    imports = [
      common
      ../../modules/nixos/base.nix
      ../../modules/nixos/home.nix
      ../../modules/nixos/desktop.nix
      ../../modules/nixos/secrets.nix
      ../../modules/nixos/recovery.nix
    ];

    nixcfg.secrets = {
      file = "${secrets}/secrets.yaml";
      keyFile = "/var/lib/test-age-key.txt";
    };
    system.activationScripts.testAgeKey = "install -Dm600 ${secrets}/key.txt /var/lib/test-age-key.txt";
    system.activationScripts.setupSecrets.deps = [ "testAgeKey" ];

    virtualisation = {
      memorySize = 2560;
      cores = 3;
      qemu.options = [ "-vga none -device virtio-gpu-pci" ];
    };

    # niri refuses to start on a virtual display without a GPU, so here it
    # runs inside cage, not through greetd and niri-session.
    services.greetd.enable = lib.mkForce false;
    services.gnome.gnome-keyring.enable = lib.mkForce false;
    services.getty.autologinUser = "alice";
    programs.bash.loginShellInit = ''
      if [ "$(tty)" = /dev/tty1 ] && [ -z "$WAYLAND_DISPLAY" ]; then
        export XDG_CURRENT_DESKTOP=niri XDG_SESSION_TYPE=wayland
        export WLR_RENDERER=pixman WLR_NO_HARDWARE_CURSORS=1
        cage -s -- niri > /tmp/niri-session.log 2>&1
      fi
    '';
    systemd.user.services.test-graphical-session = {
      bindsTo = [ "graphical-session.target" ];
      before = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${pkgs.coreutils}/bin/true";
      };
    };

    # The checkout that live configuration links into.
    system.activationScripts.checkout = {
      deps = [ "users" ];
      text = ''
        if [ ! -e ${user.checkout} ]; then
          mkdir -p ${user.checkout}
          cp -r ${../../config} ${user.checkout}/config
          chmod -R u+w ${user.checkout}
          chown -R alice:users ${user.checkout}
        fi
      '';
    };

    programs.ssh.extraConfig = ''
      Host remote
        StrictHostKeyChecking no
        UserKnownHostsFile /dev/null
    '';
    environment.systemPackages = with pkgs; [
      cage
      jq
      glib
    ];

    home-manager.users.alice.nixcfg = {
      live = true;
      groups = [
        "shell"
        "cli"
        "prebuilt"
        "desktop"
      ];
    };
  };

  nodes.remote = { pkgs, ... }: {
    imports = [
      common
      ../../modules/nixos/base.nix
      ../../modules/nixos/home.nix
    ];
    virtualisation.memorySize = 768;
    services.openssh = {
      enable = true;
      settings.StreamLocalBindUnlink = true;
    };
    users.users.alice = {
      linger = true;
      openssh.authorizedKeys.keys = [ sshKeys.snakeOilPublicKey ];
    };
    environment.systemPackages = [ pkgs.kitty ];
  };

  testScript =
    builtins.replaceStrings
      [ "@sshPrivateKey@" "@ansiCheck@" "@uvPython@" "@config@" "@defaultTheme@" "@defaultMode@" ]
      [
        "${sshKeys.snakeOilPrivateKey}"
        "${pkgs.python3}/bin/python3 ${./ansi_check.py}"
        "${uvPython}"
        "${../../config}"
        args.theme.style.default_theme
        args.theme.style.default_mode
      ]
      (builtins.readFile ./test.py);
}

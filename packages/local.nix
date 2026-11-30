{
  lib,
  pkgs,
  inputs,
  theme,
  user,
}:
let
  script =
    {
      name,
      src,
      runtimeInputs ? [ ],
      env ? { },
      python ? null,
    }:
    pkgs.runCommand name
      {
        nativeBuildInputs = [ pkgs.makeWrapper ] ++ lib.optional (python != null) python;
        meta.mainProgram = name;
      }
      ''
        install -Dm755 ${src} $out/bin/${name}
        patchShebangs $out/bin/${name}
        wrapProgram $out/bin/${name} ${
          lib.escapeShellArgs (
            lib.optionals (runtimeInputs != [ ]) [
              "--prefix"
              "PATH"
              ":"
              (lib.makeBinPath runtimeInputs)
            ]
            ++ lib.concatLists (
              lib.mapAttrsToList (k: v: [
                "--set-default"
                k
                "${v}"
              ]) env
            )
          )
        }
      '';

  nix-installer = pkgs.fetchurl {
    url = "https://github.com/NixOS/nix-installer/releases/download/2.35.4/nix-installer-x86_64-linux";
    sha256 = "60f39200fc2690bcf4da7ba3f8b2e4dee0118f487bc9f41cd4e153d1a02dce77";
  };
in
{
  inherit script nix-installer;

  theme-cli = script {
    name = "theme";
    src = ../bin/theme;
    runtimeInputs = [ pkgs.coreutils ];
    env = {
      THEME_DEFAULT = theme.style.default_theme;
      THEME_DEFAULT_MODE = theme.style.default_mode;
    };
  };

  theme-import = script {
    name = "theme-import";
    src = ../bin/theme-import;
    python = pkgs.python3.withPackages (p: [ p.pyyaml ]);
    env.TINTED_SCHEMES = inputs.tinted-schemes;
  };

  yazi-md-render = script {
    name = "yazi-md-render";
    src = ../bin/yazi-md-render;
    python = pkgs.python3.withPackages (p: [
      p.rich
      p.mdit-py-plugins
    ]);
  };

  plugin-hashes = script {
    name = "plugin-hashes";
    src = ../bin/plugin-hashes;
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.nix-prefetch-git
    ];
    env.NIX_CONFIG_FLAKE = user.checkout;
  };

  # `ssh` and `nix` are not packaged with rnvim and deploy: they come from the
  # machine, to match its SSH configuration and its Nix daemon.
  rnvim = script {
    name = "rnvim";
    src = ../bin/rnvim;
    runtimeInputs = [ pkgs.coreutils ];
  };

  deploy = script {
    name = "deploy";
    src = ../bin/deploy;
    runtimeInputs = [ pkgs.coreutils ];
    env = {
      NIX_CONFIG_FLAKE = user.checkout;
      NIX_INSTALLER = nix-installer;
      NIX_INSTALLER_SHA256 = nix-installer.outputHash;
    };
  };
}

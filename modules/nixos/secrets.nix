{
  inputs,
  lib,
  config,
  user,
  ...
}:
let
  cfg = config.nixcfg.secrets;
in
{
  imports = [ inputs.sops-nix.nixosModules.sops ];

  options.nixcfg.secrets = {
    file = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/home/thomas/.config/sops/secrets.yaml";
      description = "The sops file on the machine that holds the secrets, or null for none.";
    };
    keyFile = lib.mkOption {
      type = lib.types.str;
      default = "/home/${user.name}/.config/sops/age/keys.txt";
      description = "The age key that decrypts it; also where the sops command looks.";
    };
  };

  config = lib.mkIf (cfg.file != null) {
    sops = {
      defaultSopsFile = cfg.file;
      # The file is read on the machine, not at build time.
      validateSopsFiles = false;
      age.keyFile = cfg.keyFile;
      secrets = {
        # Read by config/bash/env.sh.
        profile-local = {
          owner = user.name;
          path = "/home/${user.name}/.profile.local";
        };
        opencode-providers.owner = user.name;
      };
    };
    environment.sessionVariables.OPENCODE_CONFIG = config.sops.secrets.opencode-providers.path;
  };
}

{ pkgs, ... }:
let
  dir = "/var/lib/nix-config";
in
{
  systemd.services.nix-config-deploy-key = {
    description = "Create the Nix signing key for deployed environments";
    wantedBy = [ "multi-user.target" ];
    before = [ "nix-daemon.service" ];
    unitConfig.ConditionPathExists = "!${dir}/deploy.key";
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "nix-config";
      UMask = "0077";
    };
    script = ''
      ${pkgs.nix}/bin/nix-store --generate-binary-cache-key nix-config-deploy-1 ${dir}/deploy.key ${dir}/deploy.pub
      chmod 644 ${dir}/deploy.pub
    '';
  };

  nix.settings.secret-key-files = [ "${dir}/deploy.key" ];
}

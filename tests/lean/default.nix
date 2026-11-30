{
  lib,
  pkgs,
  args,
  roles,
}:
let
  user = {
    name = "alice";
    description = "Alice";
    checkout = "/home/alice/nix-config";
  };
  test = pkgs.testers.runNixOSTest {
    name = "lean";
    skipTypeCheck = true;
    node.specialArgs = args // {
      inherit user;
    };

    nodes.machine = {
      imports = [
        ../../modules/nixos/base.nix
        ../../modules/nixos/home.nix
      ];
      users.users.alice.uid = 1000;
      networking.networkmanager.enable = lib.mkForce false;
      services.fwupd.enable = lib.mkForce false;
      virtualisation = {
        memorySize = 6144;
        cores = 4;
        diskSize = 20480;
      };
    };

    testScript =
      builtins.replaceStrings
        [ "@check@" "@sample@" ]
        [ "${../nvim/lean.lua}" "${../nvim/fixtures/samples/sample.lean}" ]
        (builtins.readFile ./test.py);
  };
in
roles.local.script {
  name = "test-lean";
  src = ./run;
  runtimeInputs = [ pkgs.coreutils ];
  env.LEAN_TEST_DRIVER = "${test.driver}/bin/nixos-test-driver";
}

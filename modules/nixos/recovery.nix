{ lib, user, ... }:
{
  specialisation.recovery.configuration.home-manager.users.${user.name}.nixcfg.live =
    lib.mkForce false;
}

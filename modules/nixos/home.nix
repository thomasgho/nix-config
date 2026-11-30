{
  inputs,
  user,
  defaults,
  theme,
  roles,
  placement,
  ...
}:
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = {
      inherit
        inputs
        user
        defaults
        theme
        roles
        placement
        ;
    };
    users.${user.name} = import ../home;
  };
}

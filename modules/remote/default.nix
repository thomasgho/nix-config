{
  lib,
  pkgs,
  roles,
  placement,
  revision,
}:
let
  root = ../../config;

  # A hand-written directory with its generated files linked in.
  merged =
    entry:
    pkgs.runCommand "config-${baseNameOf entry.target}" { } (
      ''
        mkdir -p $out
        cp -r --no-preserve=mode ${root + "/${entry.src}"}/. $out/
      ''
      + lib.concatStrings (
        lib.mapAttrsToList (name: path: ''
          mkdir -p "$out/${dirOf name}"
          ln -s ${path} "$out/${name}"
        '') entry.extra
      )
    );

  source =
    entry:
    if entry ? store then
      entry.store
    else if entry.extra == { } then
      root + "/${entry.src}"
    else
      merged entry;

  # share/nix-config: `home` mirrors $HOME, `targets` lists its entries,
  # `revision` names the commit it was built from.
  share =
    entries:
    assert lib.assertMsg (lib.allUnique (
      map (e: e.target) entries
    )) "two placement entries have the same target";
    pkgs.runCommand "nix-config-share" { } ''
      dir=$out/share/nix-config
      mkdir -p $dir
      ln -s ${
        pkgs.linkFarm "home" (
          map (e: {
            name = e.target;
            path = source e;
          }) entries
        )
      } $dir/home
      printf '%s\n' ${lib.escapeShellArgs (map (e: e.target) entries)} > $dir/targets
      cp ${./hook.bash} $dir/hook.bash
      echo ${lib.escapeShellArg (if revision == null then "unknown" else revision)} > $dir/revision
    '';
in
{
  env =
    {
      groups ? [
        "cli"
        "prebuilt"
      ],
      packages ? [ ],
    }:
    pkgs.buildEnv {
      name = "nix-config-env";
      paths =
        roles.cliSlim
        ++ packages
        ++ [
          pkgs.kitty.terminfo
          (share (lib.concatMap (group: placement.${group}) groups))
        ];
      pathsToLink = [
        "/bin"
        "/share"
      ];
      postBuild = ''
        substitute ${./activate.sh} $out/bin/nix-config-activate \
          --replace-fail @out@ "$out" \
          --replace-fail "/usr/bin/env bash" ${pkgs.bash}/bin/bash
        chmod +x $out/bin/nix-config-activate
      '';
    };
}

{
  lib,
  config,
  placement,
  user,
  ...
}:
let
  cfg = config.nixcfg;
  root = ../../config;
  hand =
    rel:
    if cfg.live then
      config.lib.file.mkOutOfStoreSymlink "${user.checkout}/config/${rel}"
    else
      root + "/${rel}";

  # A directory that also holds generated files is placed entry by entry,
  # descending only where a generated file sits among hand-written ones.
  expand =
    target: src: extra:
    let
      children = builtins.readDir (root + "/${src}");
      under =
        name:
        lib.mapAttrs' (n: v: lib.nameValuePair (lib.removePrefix "${name}/" n) v) (
          lib.filterAttrs (n: _: lib.hasPrefix "${name}/" n) extra
        );
      first = n: builtins.head (lib.splitString "/" n);
    in
    lib.concatMapAttrs (
      name: _:
      if under name == { } then
        { "${target}/${name}".source = hand "${src}/${name}"; }
      else
        expand "${target}/${name}" "${src}/${name}" (under name)
    ) children
    // lib.mapAttrs' (n: v: lib.nameValuePair "${target}/${n}" { source = v; }) (
      lib.filterAttrs (n: _: !(children ? ${first n})) extra
    );

  place =
    e:
    if e ? store then
      { ${e.target}.source = e.store; }
    else if e.extra == { } then
      { ${e.target}.source = hand e.src; }
    else
      expand e.target e.src e.extra;
in
{
  home.file = lib.mkMerge (map place (lib.concatMap (g: placement.${g}) cfg.groups));
}

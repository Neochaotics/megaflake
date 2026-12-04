{
  config,
  lib,
  inputs,
  ...
}:
let
  loadDir =
    args: dir:
    let
      entries = builtins.readDir dir;
    in
    lib.foldl' (
      acc: name:
      let
        path = dir + "/${name}";
        type = entries.${name};
      in
      if type == "directory" && (lib.elem "default.nix" (lib.attrNames (builtins.readDir path))) then
        acc // { ${name} = import path args; }
      else if type == "directory" && (lib.elem "lib.nix" (lib.attrNames (builtins.readDir path))) then
        acc // { ${name} = import "${path}/lib.nix" args; }
      else if type == "directory" then
        acc // { ${name} = loadDir args path; }
      else if type == "regular" && lib.hasSuffix ".nix" name then
        acc // { ${lib.removeSuffix ".nix" name} = import path args; }
      else
        acc
    ) { } (lib.attrNames entries);

in
{
  config = {
    flake.flib = lib.fix (
      self:
      loadDir {
        inherit lib inputs;
        tenantsDir = "${self.outPath}/hosts";
        flib = self;
      } inputs.lib
    );
    _module.args.flib = config.flake.flib;
  };
}

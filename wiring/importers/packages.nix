{
  inputs,
  lib,
  ...
}:
let
  # `_packages/` is a tree of `package.nix` files; flatten it to the attribute
  # names `nix build .#<name>` expects.
  flatten =
    separator: path: value:
    if lib.isDerivation value then
      { ${lib.concatStringsSep separator path} = value; }
    else if lib.isAttrs value then
      lib.concatMapAttrs (name: flatten separator (path ++ [ name ])) value
    else
      { };

  # `packagesFromDirectoryRecursive` returns a scope when it receives
  # `newScope`; keep only the packages so the flake output is a plain tree.
  extractPackages =
    value:
    let
      shouldRecurse =
        lib.isAttrs value && !(lib.isDerivation value) && value ? packages && lib.isFunction value.packages;
    in
    if shouldRecurse then lib.mapAttrs (_: extractPackages) (value.packages value) else value;
in
{
  perSystem =
    {
      system,
      ...
    }:
    let
      pkgs = import inputs.freedpom.inputs.nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          (_final: _prev: {
            local = {
              proton-cachyos-bin = inputs.freedpom.packages.${system}.proton-cachyos-bin;
              lact-vr = inputs.freedpom.packages.${system}.lact-vr;
            };
          })
          (final: _prev: {
            unstable = import inputs.freedpom.inputs.nixpkgs-unstable {
              inherit (final) config;
              system = final.stdenv.hostPlatform.system;
            };
          })
        ];
      };

      inputsScope = lib.makeScope pkgs.newScope (_self: {
        inherit inputs;
      });
      legacyPackages = extractPackages (
        lib.filesystem.packagesFromDirectoryRecursive {
          directory = inputs.packages;
          inherit (inputsScope) newScope callPackage;
        }
      );
    in
    {
      _module.args = {
        inherit pkgs;
      };

      inherit legacyPackages;
      packages = flatten "-" [ ] legacyPackages;
    };
}

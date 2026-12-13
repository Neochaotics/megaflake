{
  config,
  inputs,
  lib,
  withSystem,
  ...
}:
{
  options.configurations.nixos = lib.mkOption {
    type = lib.types.submodule {
      freeformType = lib.types.lazyAttrsOf (
        lib.types.submodule {
          options.module = lib.mkOption {
            type = lib.types.deferredModule;
          };
        }
      );
    };
  };

  config.flake.nixosConfigurations = lib.mapAttrs (
    name:
    { module, ... }:
    inputs.freedpom.inputs.nixpkgs-unstable.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        module
        {
          nixpkgs.pkgs = withSystem "x86_64-linux" (ps: ps.pkgs);
          networking.hostName = name;
          system.stateVersion = "24.11";
          nixpkgs.hostPlatform = "x86_64-linux";
        }
      ];
    }
  ) config.configurations.nixos;
}

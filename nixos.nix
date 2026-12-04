{ withSystem, inputs, ... }:
{
  perSystem =
    {
      config,
      system,
      pkgs,
      ...
    }:
    {
      # Ensure pkgs allows unfree packages
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
        };
        overlays = [
          # Expose freedpom's local packages (used by freedpom modules e.g. steam)
          (_final: _prev: {
            local.proton-cachyos-bin = inputs.freedpom.packages.${system}.proton-cachyos-bin;
            local.lact-vr = inputs.freedpom.packages.${system}.lact-vr;
          })
          # freedpom modules read `pkgs.unstable`; supply the alias here so the
          # one package set every module receives carries the unstable packages.
          (final: _prev: {
            unstable = import inputs.nixpkgs-unstable {
              inherit (final) config;
              system = final.stdenv.hostPlatform.system;
            };
          })
        ];
      };

      devShells.default = pkgs.mkShell {
        nativeBuildInputs = [
          config.agenix-rekey.package
          pkgs.age-plugin-yubikey
          pkgs.rage
        ];
      };
    };

  flake.nixosConfigurations =
    let
      inherit (inputs.nixpkgs) lib;
      hostNames = builtins.attrNames (
        lib.attrsets.filterAttrs (_name: type: type == "directory") (builtins.readDir ./hosts)
      );
      mkHost =
        hostname:
        inputs.nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            ./hosts/${hostname}
            (_: {
              networking.hostName = hostname;
              system.stateVersion = "24.11";
              nixpkgs.hostPlatform = "x86_64-linux";

              # Use the configured pkgs from perSystem
              nixpkgs.pkgs = withSystem "x86_64-linux" ({ pkgs, ... }: pkgs);

              _module.args.pkgs-stable = import inputs.nixpkgs-stable {
                system = "x86_64-linux";
                config.allowUnfree = true;
              };
              _module.args.pkgs-unstable = import inputs.nixpkgs-unstable {
                system = "x86_64-linux";
                config.allowUnfree = true;
              };
            })
          ];
          specialArgs = {
            inherit inputs hostname lib;
            inherit (inputs) self;
          };
        };
    in
    lib.genAttrs hostNames mkHost;
}

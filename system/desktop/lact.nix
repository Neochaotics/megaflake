{
  flake.modules.nixos.lact =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.freedpom.hardware.lact;
      configFile = pkgs.writeText "lact-config.yaml" cfg.configText;
    in
    {
      options.freedpom.hardware.lact = {
        enable = lib.mkEnableOption "the LACT GPU control daemon";

        configText = lib.mkOption {
          type = lib.types.lines;
          default = "";
          description = ''
            Raw LACT YAML loaded as the read-only daemon configuration.

            The fan-curve keys must stay unquoted integers, which Nix's JSON and
            YAML generators cannot emit, so the host writes the YAML verbatim.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        services.lact = {
          enable = true;
          settings = { };
        };

        environment.etc."lact/config.yaml".source = configFile;
        systemd.services.lactd.restartTriggers = [ configFile ];
      };
    };
}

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
        systemd.services.lactd = {
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          restartTriggers = [ configFile ];
          serviceConfig = {
            # LACT refuses to start if a previous instance left its socket
            # behind, and it has no socket-path option.
            ExecStartPre = "${pkgs.coreutils}/bin/rm -f /run/lactd.sock";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "10s";
          };
        };
      };
    };
}

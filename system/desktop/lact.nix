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
            Raw LACT YAML seeded into the daemon's writable state directory.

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

        /*
          LACT rewrites its config on startup, but /etc is read-only, so point
          the daemon at a writable state directory and seed the file there.
        */
        systemd.tmpfiles.rules = [
          "d /var/lib/lact 0750 root root -"
          "C+ /var/lib/lact/config.yaml 0644 root root - ${configFile}"
          "r! /run/lactd.sock"
        ];

        systemd.services.lactd = {
          # /var/lib/lact/config.yaml is seeded by tmpfiles from the generated
          # file; restart the daemon whenever that content changes so profile
          # rules and hooks apply on switch instead of at the next boot.
          restartTriggers = [ configFile ];
          serviceConfig = {
            StateDirectory = "lact";
            Environment = [
              "LACT_DAEMON_CONFIG_DIR=/var/lib/lact"
              "PATH=/run/current-system/sw/bin"
            ];
          };
        };
      };
    };
}

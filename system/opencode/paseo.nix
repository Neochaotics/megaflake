{
  flake.modules.nixos.paseo =
    {
      config,
      inputs,
      lib,
      ...
    }:
    let
      cfg = config.freedpom.services.paseo;
    in
    {
      imports = [ inputs.paseo.nixosModules.paseo ];

      options.freedpom.services.paseo = {
        enable = lib.mkEnableOption "the Paseo agent daemon";

        user = lib.mkOption {
          type = lib.types.str;
          description = "Interactive user that owns the daemon and its agent CLIs.";
        };

        dataDir = lib.mkOption {
          type = lib.types.str;
          description = "Persistent data directory for Paseo state.";
        };

        listenAddress = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1";
          description = "Address the daemon binds; keep it loopback unless a proxy fronts it.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 6767;
          description = "Port the daemon listens on.";
        };

        relay = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to enable the Paseo relay.";
        };
      };

      config = lib.mkIf cfg.enable {
        services.paseo = {
          enable = true;
          inherit (cfg)
            user
            dataDir
            listenAddress
            port
            ;
          inheritUserEnvironment = true;
          relay.enable = cfg.relay;
        };
      };
    };
}

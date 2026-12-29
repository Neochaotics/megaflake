{
  flake.modules.nixos.ssh-agent-session =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.services.sshAgentSession;
      uid = config.users.users.${cfg.user}.uid;
    in
    {
      options.services.sshAgentSession = {
        enable = lib.mkEnableOption "the system SSH agent environment";

        user = lib.mkOption {
          type = lib.types.str;
          default = "quinno";
          description = "User whose session receives the SSH agent socket path.";
        };

        socket = lib.mkOption {
          type = lib.types.str;
          default = "ssh-agent";
          description = "Agent socket name below the user's runtime directory.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = config.users.users ? ${cfg.user} && uid != null;
            message = "services.sshAgentSession.user must name an allocated user.";
          }
        ];

        environment.sessionVariables.SSH_AUTH_SOCK = "/run/user/${toString uid}/${cfg.socket}";
      };
    };

  flake.modules.hjem.ssh-agent =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.sshAgent;
    in
    {
      options.services.sshAgent = {
        enable = lib.mkEnableOption "OpenSSH private key agent";

        package = lib.mkPackageOption pkgs "openssh" { };

        socket = lib.mkOption {
          type = lib.types.str;
          default = "ssh-agent";
          example = "ssh-agent/socket";
          description = ''
            The agent socket; interpreted as a suffix to {env}`$XDG_RUNTIME_DIR`.
          '';
        };

        defaultMaximumIdentityLifetime = lib.mkOption {
          type = lib.types.nullOr lib.types.ints.positive;
          default = null;
          example = 3600;
          description = ''
            Maximum lifetime in seconds for identities added to the agent.
          '';
        };

        pkcs11Whitelist = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = ''
            Path patterns approved for PKCS#11 and FIDO authenticator
            middleware libraries.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        systemd.services.ssh-agent = {
          wantedBy = [ "default.target" ];
          description = "SSH authentication agent";
          documentation = [ "man:ssh-agent(1)" ];
          unitConfig = {
            StartLimitIntervalSec = 300;
            StartLimitBurst = 10;
          };
          serviceConfig = {
            ExecStart = "${lib.getExe' cfg.package "ssh-agent"} -D -a %t/${cfg.socket}${
              lib.optionalString (
                cfg.defaultMaximumIdentityLifetime != null
              ) " -t ${toString cfg.defaultMaximumIdentityLifetime}"
            }${
              lib.optionalString (
                cfg.pkcs11Whitelist != [ ]
              ) " -P '${lib.concatStringsSep "," cfg.pkcs11Whitelist}'"
            }";
            SuccessExitStatus = 2;
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "5s";
            UMask = "0077";
            ProtectSystem = "strict";
            ProtectHome = "read-only";
            PrivateTmp = true;
            NoNewPrivileges = true;
            RestrictAddressFamilies = [ "AF_UNIX" ];
          };
        };
      };
    };
}

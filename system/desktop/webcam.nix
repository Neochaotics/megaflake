{
  flake.modules.nixos.webcam-controls =
    {
      config,
      inputs,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.freedpom.hardware.webcamControls;
      daemon = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.webcam-controls;
      configFile = pkgs.writeText "webcam-controls.json" (
        builtins.toJSON {
          inherit (cfg)
            deviceName
            vendorId
            productId
            controls
            ;
        }
      );
    in
    {
      options.freedpom.hardware.webcamControls = {
        enable = lib.mkEnableOption "pinned UVC control values for a webcam";

        deviceName = lib.mkOption {
          type = lib.types.str;
          example = "HD Webcam C615";
          description = "Value of /sys/class/video4linux/*/name to match.";
        };

        controls = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [
            "power_line_frequency=2"
            "auto_exposure=3"
          ];
          description = ''
            v4l2-ctl control assignments applied as one batch whenever the
            camera appears. Values managed by the firmware are accepted and
            then ignored by the device, so leave them out.
          '';
        };

        vendorId = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "046d";
          description = "USB vendor ID matched against the sysfs device; empty matches any.";
        };

        productId = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "082c";
          description = "USB product ID matched against the sysfs device; empty matches any.";
        };
      };

      config = lib.mkIf cfg.enable {
        systemd.services.webcam-controls = {
          wantedBy = [ "multi-user.target" ];
          description = "Reconcile UVC controls for ${cfg.deviceName}";
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          serviceConfig = {
            Type = "exec";
            ExecStart = "${daemon}/bin/webcam-controls --config ${configFile}";
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "10s";
            ProtectSystem = "strict";
            ProtectHome = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectControlGroups = true;
            ProtectClock = true;
            ProtectHostname = true;
            PrivateTmp = true;
            NoNewPrivileges = true;
            LockPersonality = true;
            RestrictRealtime = true;
            SystemCallArchitectures = "native";
            RestrictAddressFamilies = [
              "AF_NETLINK"
              "AF_UNIX"
            ];
          };
        };
      };
    };
}

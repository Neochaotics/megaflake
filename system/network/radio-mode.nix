{
  flake.modules.nixos.radio-mode =
    {
      config,
      inputs,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.radioMode;
      radioMode = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.radio-mode;
    in
    {
      options.services.radioMode = {
        enable = lib.mkEnableOption "the Wi-Fi radio mode controller";

        interface = lib.mkOption {
          type = lib.types.str;
          default = "wlp14s0";
          description = "Wireless interface owned by the radio mode controller.";
        };

        user = lib.mkOption {
          type = lib.types.str;
          default = "quinno";
          description = "User allowed to control the radio mode socket.";
        };
      };

      config = lib.mkIf cfg.enable {
        users.groups.radio = { };
        users.users.${cfg.user}.extraGroups = [ "radio" ];

        systemd.services.iwd.wantedBy = lib.mkForce [ ];
        systemd.services.hostapd.wantedBy = lib.mkForce [ ];
        systemd.services.dnsmasq.wantedBy = lib.mkForce [ ];

        systemd.services.radio-mode = {
          description = "Wi-Fi radio mode controller";
          wantedBy = [ "multi-user.target" ];
          before = [ "graphical.target" ];
          after = [
            "systemd-networkd.service"
            "systemd-resolved.service"
          ];
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          serviceConfig = {
            Type = "exec";
            ExecStart = "${radioMode}/bin/radio-mode daemon --interface ${cfg.interface} --socket /run/radio-mode/control.sock";
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "30s";
            RuntimeDirectory = "radio-mode";
            RuntimeDirectoryMode = "0750";
            ProtectHome = true;
            PrivateTmp = true;
          };
        };
      };
    };
}

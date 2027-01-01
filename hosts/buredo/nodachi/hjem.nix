{
  flake.modules.hjem.nodachi =
    # Hjem user configuration for `quinno`.
    #
    # Option paths mirror what home-manager used, so the shape of this file is
    # recognisable: `rum.*` comes from hjem-rum, everything else from
    # `modules/hjem`.
    {
      pkgs,
      inputs,
      ...
    }:
    {
      system.session = {
        enable = true;
        variables.RADV_PERFTEST = "transfer_queue";
      };

      home.pointerCursor = {
        enable = true;
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Amber";
        hyprcursor.enable = true;
      };

      systemd.services = {
        hyprpaper = {
          description = "Hyprland wallpaper daemon";
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          wantedBy = [ "graphical-session.target" ];
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
          serviceConfig = {
            Slice = "background-graphical.slice";
            ExecStart = "${pkgs.hyprpaper}/bin/hyprpaper";
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "10s";
          };
        };

        mako = {
          description = "Lightweight Wayland notification daemon";
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          wantedBy = [ "graphical-session.target" ];
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
          serviceConfig = {
            Slice = "background-graphical.slice";
            ExecStart = "${pkgs.mako}/bin/mako";
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "10s";
          };
        };
      };

      fonts.fontconfig = {
        enable = true;
        antialiasing = true;
        hinting = "slight";
        # The HDMI panel is rotated 90 degrees; RGB subpixels would fringe.
        subpixelRendering = "none";
        defaultFonts.monospace = [ "Terminess Nerd Font Mono" ];
      };

      packages = with pkgs; [
        inputs.freedpom.packages.${pkgs.stdenv.hostPlatform.system}.sone-patched
        stremio-linux-shell
        warzone2100
        bleachbit
        gh
        nil
        nixd
        openssh
        wireguard-tools
        nvd
        nix-output-monitor
        p7zip
        unzip
        xz
        ungoogled-chromium
        man-db
        xdg-user-dirs
        nerd-fonts.terminess-ttf
        hyprpaper
        mako
        mpv
        hyprshot
        playerctl
      ];
    };
}

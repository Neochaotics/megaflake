_: {
  flake.modules.nixos.uwsm-session =
    # uwsm session launcher on tty1.
    #
    # Ported from freedpom's `modules/desktop/uwsm-session.nix` so the session
    # start lives here instead of a per-user unit. Enable with
    # `services.uwsm-session.enable`; the launcher is a *system* service because
    # only system scope can grab tty1, establish the PAM/logind seat session, and
    # displace `getty@tty1`. The compositor itself still runs as `user` inside
    # their own systemd user manager.
    #
    # Compositor-agnostic: `compositor` is passed straight through to `uwsm start`
    # (executable name, Desktop Entry ID such as `hyprland-uwsm.desktop`, or uwsm's
    # `select`/`default`), so any compositor with a wayland-sessions entry works.
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.services.uwsm-session;
    in
    {
      options.services.uwsm-session = {
        enable = lib.mkEnableOption "uwsm Wayland session on tty1";

        user = lib.mkOption {
          type = lib.types.str;
          default = "quinno";
          description = "Seat user owning the uwsm console session on tty1.";
        };

        compositor = lib.mkOption {
          type = lib.types.str;
          default = "default";
          example = "hyprland-uwsm.desktop";
          description = ''
            Compositor argument passed to `uwsm start`: an executable name, a
            Desktop Entry ID from wayland-sessions
            (e.g. `hyprland-uwsm.desktop`, `sway-uwsm.desktop`), or uwsm's
            `select`/`default` keywords.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        programs.uwsm.enable = true;

        # Keep `getty@tty1` out of the way entirely while the uwsm session owns
        # tty1. `switch-to-configuration switch` pulls in `autovt@tty1.service`
        # (the NixOS getty module adds it to `getty.target` whenever no display
        # manager is enabled) and starting it trips uwsm-session's `Conflicts=`,
        # which kills the running session on every rebuild. Masking the instance
        # plus dropping the getty.target want mirrors what NixOS does when
        # `services.displayManager` is enabled, and makes any start attempt a
        # harmless no-op.
        systemd.services."getty@tty1".enable = false;
        systemd.targets.getty.wants = lib.mkForce [ ];

        systemd.services."uwsm-session" = {
          description = "uwsm default Wayland session";
          wantedBy = [ "graphical.target" ];
          after = [
            "systemd-user-sessions.service"
            "systemd-logind.service"
            "plymouth-quit-wait.service"
            "sound.target"
            "bluetooth.target"
          ];
          conflicts = [ "getty@tty1.service" ];
          # A rebuild that edits this unit should not tear down the live session;
          # the mask/want changes above take effect via daemon-reload anyway.
          restartIfChanged = false;
          startLimitIntervalSec = 300;
          startLimitBurst = 5;
          serviceConfig = {
            Type = "simple";
            User = cfg.user;
            PAMName = "login";
            TTYPath = "/dev/tty1";
            TTYReset = true;
            TTYVHangup = true;
            TTYVTDisallocate = true;
            StandardInput = "tty";
            StandardOutput = "journal";
            StandardError = "journal";
            ExecStart = "${lib.getExe config.programs.uwsm.package} start -- ${cfg.compositor}";
            # Upstream stop order (see `uwsm stop -h` and the uwsm README "How to
            # stop"): stop the user-scope compositor service and systemd tears
            # down the session targets in order; only then does the main process
            # exit and Restart=always start clean. Without this, stopping the
            # system unit only kills signal-handler/start-wait while a wedged
            # compositor keeps holding DRM/tty1, and the restart wedges on top of
            # it. Runs as the seat user (same User=/PAM session as ExecStart), so
            # the user bus is reachable exactly as it is for `start --wait`.
            # Exits 0 when no compositor runs; TimeoutStopSec bounds a wedged
            # compositor's SIGTERM->SIGKILL escalation in user scope (kept above
            # the user manager's default stop timeout so the ordered kill
            # completes before the stop phase is cut off).
            ExecStop = [ "${lib.getExe config.programs.uwsm.package} stop" ];
            TimeoutStopSec = 120;
            Restart = "always";
            RestartSec = "5s";
          };
        };
      };
    };
}

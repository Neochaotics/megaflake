{
  flake.modules.nixos.webcam-controls =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.freedpom.hardware.webcamControls;

      apply = pkgs.writeShellApplication {
        name = "webcam-controls";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.v4l-utils
        ];
        text = ''
          device_name=${lib.escapeShellArg cfg.deviceName}
          controls=${lib.escapeShellArg (lib.concatStringsSep "," cfg.controls)}

          # Numbering moves between boots and v4l2loopback claims a node of its
          # own, so resolve the capture node from sysfs instead of hardcoding it.
          find_node() {
            for dir in /sys/class/video4linux/video*; do
              [ -r "$dir/name" ] || continue
              [ "$(cat "$dir/name")" = "$device_name" ] || continue
              # index 0 is capture; the metadata node carries the same name.
              [ "$(cat "$dir/index")" = "0" ] || continue
              [ -c "/dev/$(basename "$dir")" ] || continue
              echo "/dev/$(basename "$dir")"
              return 0
            done
            return 1
          }

          # The node usually appears a moment before the UVC interface is ready.
          found=0
          for _ in $(seq 1 10); do
            if node=$(find_node); then
              found=1
              if v4l2-ctl -d "$node" --set-ctrl="$controls"; then
                exit 0
              fi
            fi
            sleep 1
          done

          # Booting without the camera plugged in is not a failure.
          if [ "$found" -eq 0 ]; then
            echo "webcam-controls: $device_name not present" >&2
            exit 0
          fi

          echo "webcam-controls: $device_name did not accept $controls" >&2
          exit 1
        '';
      };

      match = lib.concatStringsSep ", " (
        [
          ''ACTION=="add"''
          ''SUBSYSTEM=="video4linux"''
        ]
        ++ lib.optional (cfg.vendorId != "") ''ATTRS{idVendor}=="${cfg.vendorId}"''
        ++ lib.optional (cfg.productId != "") ''ATTRS{idProduct}=="${cfg.productId}"''
        ++ [
          ''TAG+="systemd"''
          ''ENV{SYSTEMD_WANTS}+="webcam-controls.service"''
        ]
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
            v4l2-ctl control assignments, applied as one batch whenever the
            camera appears. Values the firmware manages itself, such as gain
            under automatic exposure, are accepted and then ignored by the
            device, so leave them out.
          '';
        };

        vendorId = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "046d";
          description = "USB vendor ID used to match the udev event. Empty matches any.";
        };

        productId = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "082c";
          description = "USB product ID used to match the udev event. Empty matches any.";
        };
      };

      config = lib.mkIf cfg.enable {
        systemd.services.webcam-controls = {
          # udev starts it on hotplug; this covers the camera already being
          # present when the system boots.
          wantedBy = [ "multi-user.target" ];
          description = "Pin UVC controls for ${cfg.deviceName}";
          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.getExe apply;
          };
        };

        services.udev.extraRules = match;
      };
    };
}

_: {
  flake.modules.nixos.displays =
    {
      config,
      inputs,
      lib,
      pkgs,
      ...
    }:
    {
      options.freedpom.hardware.displays = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              includeKernelParams = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Whether to add a video= kernel parameter for this display";
                example = true;
              };

              edid = lib.mkOption {
                type = lib.types.nullOr lib.types.path;
                default = null;
                description = ''
                  EDID blob overriding this output's firmware EDID. Installed
                  as edid/<output>.bin and selected with drm.edid_firmware.
                '';
              };

              forceOn = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = ''
                  Append the 'e' flag to the video= kernel parameter so the
                  output is forced on at boot.
                '';
              };

              resolution = lib.mkOption {
                type = lib.types.submodule {
                  options = {
                    width = lib.mkOption {
                      type = lib.types.int;
                      default = 1920;
                      description = "Width of the display in pixels.";
                      example = 2560;
                    };
                    height = lib.mkOption {
                      type = lib.types.int;
                      default = 1080;
                      description = "Height of the display in pixels.";
                      example = 1440;
                    };
                  };
                };
                default = { };
                description = "Display resolution.";
              };

              framerate = lib.mkOption {
                type = lib.types.int;
                default = 60;
                description = "Refresh rate in Hz.";
                example = 144;
              };

              scale = lib.mkOption {
                type = lib.types.either lib.types.int lib.types.float;
                default = 1.0;
                description = "Scaling factor (1.0 = 100%, 1.5 = 150%, etc.).";
                example = 1.25;
              };

              position = lib.mkOption {
                type = lib.types.str;
                default = "auto";
                description = "Position of the display relative to others (e.g., '1920x0').";
                example = "3840x0";
              };

              transform = lib.mkOption {
                type = lib.types.enum [
                  0
                  1
                  2
                  3
                ];
                default = 0;
                description = ''
                  Rotation of the display:
                  0 = normal, 1 = 90°, 2 = 180°, 3 = 270°.
                '';
                example = 1;
              };

              colorDepth = lib.mkOption {
                type = lib.types.enum [
                  8
                  10
                  16
                  24
                  32
                ];
                default = 24;
                description = "Color depth in bits per pixel.";
                example = 10;
              };

              vrr = lib.mkOption {
                type = lib.types.enum [
                  0
                  1
                  2
                  3
                ];
                default = 0;
                description = ''
                  Variable refresh rate (VRR) mode:
                  0 = disabled, 1 = enabled, 2 = automatic, 3 = force.
                '';
                example = 1;
              };

              mirror = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Name of another display to mirror.";
                example = "HDMI-1";
              };

              colorProfile = lib.mkOption {
                type = lib.types.nullOr (
                  lib.types.enum [
                    "auto"
                    "srgb"
                    "wide"
                    "edid"
                    "hdr"
                    "hdredid"
                  ]
                );
                default = null;
                description = "Color management profile to apply.";
                example = "hdr";
              };

              sdrBrightness = lib.mkOption {
                type = lib.types.nullOr lib.types.float;
                default = null;
                description = "SDR brightness multiplier when HDR is enabled.";
                example = 1.2;
              };

              sdrSaturation = lib.mkOption {
                type = lib.types.nullOr lib.types.float;
                default = null;
                description = "SDR saturation multiplier when HDR is enabled.";
                example = 0.98;
              };

              workspaces = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                description = "Workspaces assigned to this display.";
                example = [
                  "1"
                  "2"
                  "3"
                ];
              };

              identifiers = {
                description = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Description as listed by monitors EDID";
                  example = "ASUSTek COMPUTER INC ASUS VG32VQ1B 0x0003A472";
                };

                manufacturer = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Manufacturer as listed by monitors EDID";
                  example = "ASUSTek COMPUTER INC";
                };

                model = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Model number as listed by monitors EDID";
                  example = "ASUS VG32VQ1B";
                };

                serial = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Serial number as listed by monitors EDID";
                  example = "0x0003A472";
                };
              };
            };
          }
        );
        default = { };
        description = "Configuration for each connected display.";
        example = {
          "DP-1" = {
            includeKernelParams = true;
            resolution = {
              width = 2560;
              height = 1440;
            };
            framerate = 144;
            scale = 1.0;
            position = "0x0";
            transform = 0;
            color_depth = 10;
            vrr = 1;
            mirror = null;
            colorProfile = "hdr";
            sdrBrightness = 1.2;
            sdrSaturation = 0.98;
            workspaces = [
              "1"
              "2"
              "3"
            ];
          };
        };
      };
      config =
        let
          system = pkgs.stdenv.hostPlatform.system;
          installTree = inputs.self.packages.${system}.install-tree;
          displayTools = inputs.self.packages.${system}.display-tools;

          displays = config.freedpom.hardware.displays or { };
          withEdid = lib.filterAttrs (_: disp: disp.edid != null) displays;

          edidFirmware = derivation {
            name = "edid-firmware";
            inherit system;
            builder = "${installTree}/bin/install-tree";
            args = lib.concatLists (
              lib.mapAttrsToList (
                name: disp: [
                  "--file"
                  "lib/firmware/edid/${name}.bin=${disp.edid}"
                ]
              ) withEdid
            );
          };

          videoParams = lib.flatten (
            lib.mapAttrsToList (
              name: disp:
              let
                width = toString (disp.resolution.width or 1920);
                height = toString (disp.resolution.height or 1080);
                rate = toString (disp.framerate or 60);
                forceFlag = lib.optionalString disp.forceOn "e";
              in
              if disp.includeKernelParams then
                [ "video=${name}:${width}x${height}@${rate}${forceFlag}" ]
              else if disp.forceOn then
                [ "video=${name}:${forceFlag}" ]
              else
                [ ]
            ) displays
          );
        in
        {
          hardware.display.edid.enable = true;

          hardware.display.edid.packages = lib.optional (withEdid != { }) edidFirmware;

          hardware.display.outputs = lib.mapAttrs' (
            name: _: lib.nameValuePair name { edid = "${name}.bin"; }
          ) withEdid;

          boot.kernelParams = videoParams;

          environment.systemPackages = with pkgs; [
            libdisplay-info
            read-edid
            wxedid
            rwedid
            i2c-tools
            ddcutil
            brightnessctl
            displayTools
          ];
        };
    };
}

_: {
  flake.modules.nixos.displays =
    {
      lib,
      config,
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
          displays = config.freedpom.hardware.displays or { };
          withEdid = lib.filterAttrs (_: disp: disp.edid != null) displays;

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

          hardware.display.edid.packages = lib.optional (withEdid != { }) (
            pkgs.runCommandLocal "edid-firmware" { } ''
              mkdir -p $out/lib/firmware/edid
              ${lib.concatStringsSep "\n" (
                lib.mapAttrsToList (
                  name: disp: "install -m644 ${disp.edid} $out/lib/firmware/edid/${name}.bin"
                ) withEdid
              )}
            ''
          );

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
            (writeShellApplication {
              name = "edid-dump";
              runtimeInputs = [
                coreutils
                ddcutil
                gawk
                gnused
                i2c-tools
                libdisplay-info
              ];
              text = ''
                out="''${1:-edid}"
                mkdir -p "$out"

                hex_to_bin() {
                  tr ' ' '\n' | sed -n 's/^0x//p' | while read -r b; do
                    printf '%b' "\\x$b"
                  done
                }

                read_block() {
                  local bus="$1" block="$2"
                  local seg=$((block / 2))
                  local off=$(((block % 2) * 128))
                  if [ "$block" -lt 2 ]; then
                    i2ctransfer -y "$bus" \
                      w1@0x50 "$(printf '0x%02x' "$off")" \
                      r128@0x50 2>/dev/null | hex_to_bin
                  else
                    i2ctransfer -y "$bus" \
                      w1@0x30 "$(printf '0x%02x' "$seg")" \
                      w1@0x50 "$(printf '0x%02x' "$off")" \
                      r128@0x50 2>/dev/null | hex_to_bin
                  fi
                }

                found=0
                while read -r conn bus; do
                  [ -n "$conn" ] || continue
                  name="''${conn#*-}"
                  busnum="''${bus##*/dev/i2c-}"
                  busnum="''${busnum#i2c-}"

                  tmp="$(mktemp)"
                  if ! read_block "$busnum" 0 > "$tmp"; then
                    echo "edid-dump: failed to read $name" >&2
                    rm -f "$tmp"
                    continue
                  fi
                  if [ "$(stat -c%s "$tmp")" -ne 128 ]; then
                    echo "edid-dump: short read for $name" >&2
                    rm -f "$tmp"
                    continue
                  fi

                  ext="$(od -An -tu1 -j126 -N1 "$tmp" | tr -d ' ')"
                  blocks=$((ext + 1))
                  for ((b = 1; b < blocks; b++)); do
                    read_block "$busnum" "$b" >> "$tmp"
                  done

                  mv "$tmp" "$out/$name.bin"
                  di-edid-decode "$out/$name.bin" > "$out/$name.txt" 2>&1 || true
                  printf '%-12s %s bytes (%s block(s))\n' \
                    "$name" "$(stat -c%s "$out/$name.bin")" "$blocks"
                  found=1
                done < <(
                  ddcutil detect --brief 2>/dev/null | awk '
                    /I2C bus:/       { sub(/.*I2C bus: */, ""); bus = $0 }
                    /DRM connector:/ { sub(/.*DRM connector: */, ""); print $0, bus }
                  '
                )

                if [ "$found" -eq 0 ]; then
                  echo "edid-dump: no DDC/DRM displays found" >&2
                  exit 1
                fi
              '';
            })
            (writeShellApplication {
              name = "monitor-brightness";
              runtimeInputs = [
                brightnessctl
                coreutils
                ddcutil
                gnused
              ];
              text = ''
                action="''${1:-up}"
                step="''${2:-10}"

                # Prefer the kernel ddcci backlight; drive all panels, and fall
                # through to ddcutil if logind denies the write.
                backlights=(/sys/class/backlight/ddcci*)
                if [ -e "''${backlights[0]}" ]; then
                  ok=0
                  for path in "''${backlights[@]}"; do
                    dev=$(basename "$path")
                    case "$action" in
                      up) brightnessctl --device "$dev" set "''${step}%+" && ok=1 ;;
                      down) brightnessctl --device "$dev" set "''${step}%-" && ok=1 ;;
                      set) brightnessctl --device "$dev" set "''${step}%" && ok=1 ;;
                      get)
                        if val=$(brightnessctl --device "$dev" get); then
                          printf '%s: %s\n' "$dev" "$val"
                          ok=1
                        fi
                        ;;
                      *)
                        echo "usage: monitor-brightness {up|down|set|get} [value]" >&2
                        exit 2
                        ;;
                    esac
                  done
                  if [ "$ok" = 1 ]; then
                    exit 0
                  fi
                fi

                mapfile -t buses < <(
                  ddcutil detect --brief 2>/dev/null \
                    | sed -n 's/.*I2C bus: *//p' \
                    | sed 's#^/dev/i2c-##; s#^i2c-##' \
                    | sort -u
                )
                if [ "''${#buses[@]}" -eq 0 ]; then
                  echo "monitor-brightness: no DDC monitors found" >&2
                  exit 1
                fi

                ok=0
                for bus in "''${buses[@]}"; do
                  case "$action" in
                    up) ddcutil --bus "$bus" setvcp 10 + "$step" && ok=1 ;;
                    down) ddcutil --bus "$bus" setvcp 10 - "$step" && ok=1 ;;
                    set) ddcutil --bus "$bus" setvcp 10 "$step" && ok=1 ;;
                    get) ddcutil --bus "$bus" getvcp 10 && ok=1 ;;
                    *)
                      echo "usage: monitor-brightness {up|down|set|get} [value]" >&2
                      exit 2
                      ;;
                  esac
                done
                if [ "$ok" = 0 ]; then
                  echo "monitor-brightness: DDC update failed" >&2
                  exit 1
                fi
              '';
            })
          ];
        };
    };
}

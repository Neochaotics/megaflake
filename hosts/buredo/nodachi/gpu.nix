{
  configurations.nixos.nodachi.module =
    { pkgs, ... }:
    {
      freedpom.hardware.lact = {
        enable = false;
        configText = ''
          daemon:
            log_level: warn
            # Allow the desktop user to switch profiles with `lact-vr` without sudo.
            admin_user: quinno

          gpus:
            1002:73A5-1DA2:441D-0000:03:00.0:
              # -100 mV undervolt: efficiency. After repasting, clpeak peak junction
              # dropped from 110C to 77C, so this is comfortable margin.
              voltage_offset: -100
              # 255W is the hardware floor (power1_cap_min); the driver clamps any
              # lower request up to it. Efficient/silent for desktop and compute.
              power_cap: 255.0
              # POWER_SAVING power profile (index 2): aggressive idle downclocking,
              # low fan activity. LACT requires performance_level: manual for
              # power_profile_mode_index.
              performance_level: manual
              power_profile_mode_index: 2
              # Moderate fan curve on junction (hotspot). Repaste means the old
              # aggressive curve is no longer needed for desktop idle.
              fan_control_enabled: true
              fan_control_settings:
                mode: curve
                temperature_key: junction
                interval_ms: 500
                curve:
                  45: 0.35
                  60: 0.6
                  75: 0.9
                  90: 1.0

          profiles:
            Gaming:
              gpus:
                1002:73A5-1DA2:441D-0000:03:00.0:
                  # IMPORTANT: LACT profiles replace the whole GPU config, so the
                  # thermal protections MUST be repeated here or they'd be dropped
                  # while gaming (the exact worst time).
                  # Measured (bench v2 matrix): raising max_core_clock to 2725 with
                  # -85 mV gave +0.13% graphics score and -4% compute throughput,
                  # so clocks stay stock; the profile exists purely to grant extra
                  # power headroom while keeping the proven -100 mV undervolt.
                  # 325W: card TBP spec is 335W (sysfs max 340W); post-repaste
                  # junction stays <80C at full load — large margin to the 95C
                  # bench-abort line.
                  voltage_offset: -100
                  power_cap: 325.0
                  fan_control_enabled: true
                  fan_control_settings:
                    mode: curve
                    temperature_key: junction
                    interval_ms: 500
                    curve:
                      45: 0.35
                      60: 0.6
                      75: 0.9
                      90: 1.0
                  performance_level: manual
                  power_profile_mode_index: 1
              # Free the GPU for the game: pause unloads every model and rejects
              # requests until the game exits, then resume returns to on-demand.
              hooks:
                activated: "${pkgs.curl}/bin/curl -fsS -X POST http://127.0.0.1:8080/api/models/pause"
                deactivated: "${pkgs.curl}/bin/curl -fsS -X POST http://127.0.0.1:8080/api/models/resume"
              rule:
                type: gamemode

            Compute:
              gpus:
                1002:73A5-1DA2:441D-0000:03:00.0:
                  # Compute profile for AI/OpenCL workloads. power_profile_mode 5
                  # optimizes GPU power management for sustained compute throughput
                  # rather than bursty graphics. The process rule selects it while
                  # llama-server is loaded; Gaming is listed first, so a running
                  # game always wins.
                  voltage_offset: -100
                  power_cap: 255.0
                  fan_control_enabled: true
                  fan_control_settings:
                    mode: curve
                    temperature_key: junction
                    interval_ms: 500
                    curve:
                      45: 0.35
                      60: 0.6
                      75: 0.9
                      90: 1.0
                  performance_level: manual
                  power_profile_mode_index: 5
              rule:
                type: process
                filter:
                  name: llama-server

            VR:
              gpus:
                1002:73A5-1DA2:441D-0000:03:00.0:
                  # VR profile: 325W headroom for sustained high-framerate VR.
                  # power_profile_mode 4 optimizes for low-latency VR render loops.
                  voltage_offset: -100
                  power_cap: 325.0
                  performance_level: manual
                  power_profile_mode_index: 4
                  fan_control_enabled: true
                  fan_control_settings:
                    mode: curve
                    temperature_key: junction
                    interval_ms: 500
                    curve:
                      45: 0.35
                      60: 0.6
                      75: 0.9
                      90: 1.0

          # VR has no automatic rule: use `lact-vr on` and `lact-vr off`.
          auto_switch_profiles: true
        '';
      };
    };
}

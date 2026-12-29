{
  flake.modules.nixos.local-llm =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.freedpom.services.localLlm;
      store = config.freedpom.modelStore;
      inherit (store) models;

      /*
        Vulkan rather than HIP: on RDNA2 the decode throughput is within noise
        of ROCm while the closure is a fraction of the size and needs no
        gfx-version overrides. llama-cpp-rocm is a drop-in replacement here.
      */
      llama-cpp = pkgs.llama-cpp-vulkan;
      llama-server = lib.getExe' llama-cpp "llama-server";

      /*
        Everything is pinned to the discrete card (Vulkan0). The Raphael iGPU
        is exposed as a 512 MiB Vulkan device and would otherwise be a valid
        default; `llama-server --list-devices` confirms the ordering.
      */
      commonArgs = [
        "--host"
        "127.0.0.1"
        "--port"
        "\${PORT}"
        "--device"
        cfg.device
        "-ngl"
        "999"
        "--flash-attn"
        "on"
        "--jinja"
        # Halve the KV cache footprint; the dense 27B needs the headroom for
        # a full 32k window on a 16 GiB card.
        "-ctk"
        "q8_0"
        "-ctv"
        "q8_0"
        "-ub"
        "1024"
        "-b"
        "2048"
        "--threads"
        "8"
        "--threads-batch"
        "8"
        # Load straight to VRAM instead of mmapping the weights into page cache
        # that the rest of the desktop then has to fight for.
        "--load-mode"
        "none"
        "--no-webui"
      ];

      mkCmd = args: lib.concatStringsSep " " ([ llama-server ] ++ commonArgs ++ args);
    in
    {
      options.freedpom.services.localLlm = {
        enable = lib.mkEnableOption "the local llama.cpp inference endpoint";

        port = lib.mkOption {
          type = lib.types.port;
          default = 8080;
          description = "Port llama-swap listens on (loopback only).";
        };

        device = lib.mkOption {
          type = lib.types.str;
          default = "Vulkan0";
          description = "llama.cpp device used for both models.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = store.enable;
            message = "freedpom.services.localLlm requires freedpom.modelStore.enable = true";
          }
          {
            assertion = models ? coder && models ? research;
            message = "freedpom.services.localLlm expects model-store entries 'coder' and 'research'";
          }
        ];

        services.llama-swap = {
          enable = true;
          listenAddress = "127.0.0.1";
          inherit (cfg) port;

          settings = {
            # Weights are prefetched and verified by model-store-fetch, so the
            # only thing this timeout covers is loading them into VRAM.
            healthCheckTimeout = 300;
            logLevel = "info";

            models = {
              /*
                Tiel-Coder is Ornith-1.5 (Qwen3.5-MoE) re-quantised with a
                coding imatrix and the terse "Sharp" template baked in. With
                only 3B active parameters it keeps edit loops fast even though
                the weights sit close to the card's VRAM ceiling.
              */
              coder = {
                cmd = mkCmd [
                  "--alias"
                  "coder"
                  "-c"
                  "32768"
                  # Text only: skip the vision projector.
                  "--no-mmproj"
                  "-m"
                  (lib.escapeShellArg "${store.root}/current/coder/${models.coder.entrypoint}")
                ];
                ttl = 900;
              };

              /*
                Dirk is stock Qwen3.8-27B retemplated (same weights) and is the
                strongest dense model that still fits: vision, 262k native
                context, and roughly half the thinking tokens of the stock
                template. The vision projector stays enabled for diagrams.
              */
              research = {
                cmd = mkCmd (
                  [
                    "--alias"
                    "research"
                    "-c"
                    "32768"
                    "-m"
                    (lib.escapeShellArg "${store.root}/current/research/${models.research.entrypoint}")
                  ]
                  ++ lib.optionals (models.research.mmproj != null) [
                    "--mmproj"
                    (lib.escapeShellArg "${store.root}/current/research/${models.research.mmproj}")
                  ]
                );
                ttl = 900;
              };
            };
          };
        };

        /*
          The service gets a static uid so the store, cache and cgroup
          accounting are stable; DynamicUser would change the uid on every
          restart and PrivateUsers would drop the supplementary render group.
        */
        users.groups.llama = { };
        users.users.llama = {
          isSystemUser = true;
          group = "llama";
          extraGroups = [ "render" ];
        };

        /*
          The model tree is owned by modelstore and only ever read here; the
          unit also runs with ProtectSystem=strict, so the remount is belt and
          braces against a future loosening of the module's sandbox.

          MemoryMax bounds the whole cgroup (llama-swap + llama-server), so the
          kernel OOM killer stops this unit instead of taking the desktop down.
          Weights live in VRAM, so the cap only has to cover the load staging
          buffers; tighten it after reading MemoryPeak.
        */
        systemd.services.llama-swap = {
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          unitConfig.RequiresMountsFor = [ store.root ];
          serviceConfig = {
            ReadOnlyPaths = [ store.root ];
            Restart = "on-failure";
            RestartSec = lib.mkForce "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "30s";
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectControlGroups = true;
            ProtectClock = true;
            ProtectHostname = true;
            NoNewPrivileges = true;
            LockPersonality = true;
            RestrictRealtime = true;
            SystemCallArchitectures = "native";
            CapabilityBoundingSet = [ ];
            AmbientCapabilities = [ ];

            DynamicUser = lib.mkForce false;
            PrivateUsers = lib.mkForce false;
            User = "llama";
            Group = "llama";

            MemoryHigh = "6G";
            MemoryMax = "10G";
            MemorySwapMax = "2G";
            OOMPolicy = "stop";
            TasksMax = 512;

            # Yield to games and desktop work under contention.
            Nice = 10;
            CPUWeight = 20;
            IOWeight = 10;
            IOSchedulingClass = "idle";
          };
        };
      };
    };
}

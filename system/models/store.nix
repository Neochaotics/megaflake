{
  flake.modules.nixos.model-store =
    {
      config,
      inputs,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.freedpom.modelStore;
      reconciler = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.model-store-reconcile;

      /*
        The Go downloader is built by the lib and used only as the FOD
        builder; it is never installed as a command, and the derivation
        references its main-store path directly so nothing has to be copied
        into the private store.
      */
      fetchmodel = import "${inputs.lib}/fetchmodel.nix" { inherit lib pkgs; };

      /*
        A private Nix store rooted at cfg.root: each model is a single
        fixed-output derivation whose output directory is verified by Nix and
        never referenced from the system store.
      */
      storeUri = "local?store=${cfg.root}/store&state=${cfg.root}/var/nix&log=${cfg.root}/var/log/nix";

      modelType = lib.types.submodule {
        options = {
          repo = lib.mkOption {
            type = lib.types.str;
            description = "Hugging Face repo, e.g. org/name.";
          };

          rev = lib.mkOption {
            type = lib.types.str;
            description = "Pinned commit; the tree hash pins the bytes.";
          };

          hash = lib.mkOption {
            type = lib.types.str;
            description = "Recursive (NAR) sha256 of the downloaded directory.";
          };

          include = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ "*.gguf" ];
            description = "Globs resolved at build time (no slash = top-level only).";
          };

          entrypoint = lib.mkOption {
            type = lib.types.str;
            description = "Primary file consumers should open.";
          };

          mmproj = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Optional vision projector file.";
          };
        };
      };

      mkExpr =
        name: model:
        pkgs.writeText "fetchmodel-${name}.nix"
          (fetchmodel.fetch {
            inherit name;
            inherit (model)
              repo
              rev
              hash
              include
              ;
          }).expression;

      manifestFile = pkgs.writeText "model-store-manifest.json" (
        builtins.toJSON {
          inherit (cfg) root;
          inherit storeUri;
          nix = lib.getExe config.nix.package;
          models = lib.mapAttrs (name: model: {
            expressionFile = "${mkExpr name model}";
          }) cfg.models;
        }
      );
    in
    {
      options.freedpom.modelStore = {
        enable = lib.mkEnableOption "the pinned, out-of-store model store";

        root = lib.mkOption {
          type = lib.types.str;
          default = "/nix/models";
          description = ''
            Directory holding the private store. It must be outside
            /nix/store so weights never enter a closure or a binary cache.
          '';
        };

        models = lib.mkOption {
          type = lib.types.attrsOf modelType;
          default = { };
          description = "Pinned model catalog; consumers address current/<model>/<file>.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = !(lib.hasPrefix "/nix/store" cfg.root);
            message = "freedpom.modelStore.root must live outside /nix/store";
          }
        ];

        users.groups.modelstore = { };
        users.users.modelstore = {
          isSystemUser = true;
          group = "modelstore";
        };

        systemd.tmpfiles.rules = [
          "d ${cfg.root} 0755 modelstore root -"
          "z ${cfg.root} 0755 modelstore root -"
          "d ${cfg.root}/current 0755 modelstore root -"
          # Dead cache from the previous -hf setup; a second copy if kept.
          "R! /var/cache/llama-swap/huggingface"
        ];

        systemd.services.model-store-fetch = {
          description = "Reconcile pinned model trees into the private model store";
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];
          startLimitIntervalSec = 300;
          startLimitBurst = 10;
          restartTriggers = [ manifestFile ];
          unitConfig.RequiresMountsFor = [ cfg.root ];
          environment.HOME = cfg.root;
          serviceConfig = {
            Type = "exec";
            ExecStart = "${reconciler}/bin/model-store-reconcile --config ${manifestFile}";
            User = "modelstore";
            UMask = "0022";
            ProtectSystem = "strict";
            ProtectHome = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectClock = true;
            ProtectHostname = true;
            ReadWritePaths = [ cfg.root ];
            PrivateTmp = true;
            NoNewPrivileges = true;
            LockPersonality = true;
            RestrictRealtime = true;
            SystemCallArchitectures = "native";
            RestrictAddressFamilies = [
              "AF_INET"
              "AF_INET6"
              "AF_UNIX"
            ];
            Restart = "on-failure";
            RestartSec = "2s";
            RestartSteps = 5;
            RestartMaxDelaySec = "120s";
            TimeoutStopSec = "30s";
            # Nix's cgroup support needs the subtree delegated; the build also
            # passes --option use-cgroups false as a fallback.
            Delegate = "yes";
          };
        };
      };
    };
}

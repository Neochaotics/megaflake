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

      nix = lib.getExe config.nix.package;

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

      fetchLines = lib.concatMapStrings (
        name:
        let
          model = cfg.models.${name};
        in
        ''
          install -d ${lib.escapeShellArg "${cfg.root}/current"}
          ${nix} build --store ${lib.escapeShellArg storeUri} \
            --option substituters "" \
            --option use-cgroups false \
            --option auto-allocate-uids false \
            --option sandbox false \
            --expr "$(< ${mkExpr name model})" \
            --out-link ${lib.escapeShellArg "${cfg.root}/current/${name}"}
        ''
      ) (lib.attrNames cfg.models);

      modelCases = lib.concatMapStrings (name: ''
        ${lib.escapeShellArg name})
          # Declared model: drop the legacy per-file directory layout; keep
          # an existing tree symlink (nix build replaces it atomically).
          [ -L "$link" ] || rm -rf "$link"
          ;;
      '') (lib.attrNames cfg.models);

      script = ''
                set -euo pipefail

                # Drop links for models that are no longer declared; the only gc below
                # reclaims their trees.
                for link in ${lib.escapeShellArg cfg.root}/current/*; do
                  [ -e "$link" ] || [ -L "$link" ] || continue
                  case "$(basename "$link")" in
        ${modelCases}          *) rm -rf "$link" ;;
                  esac
                done

                ${fetchLines}
                # Revisions are pinned, so GC only ever has work after a rev change.
                ${nix} store gc --store ${lib.escapeShellArg storeUri}
      '';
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
          description = "Fetch pinned model trees into the private model store";
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];
          unitConfig.RequiresMountsFor = [ cfg.root ];
          path = with pkgs; [
            coreutils
            bzip2
            gzip
            xz
          ];
          environment = {
            HOME = cfg.root;
          };
          inherit script;
          serviceConfig = {
            # Not oneshot: boot and switch must not block on a first pull.
            Type = "exec";
            User = "modelstore";
            UMask = "0022";
            ProtectSystem = "strict";
            ReadWritePaths = [ cfg.root ];
            PrivateTmp = true;
            ProtectHome = true;
            NoNewPrivileges = true;
            RestrictAddressFamilies = [
              "AF_INET"
              "AF_INET6"
              "AF_UNIX"
            ];
            Restart = "on-failure";
            RestartSec = "30min";
            # Nix's cgroup support needs the subtree delegated; the build also
            # passes --option use-cgroups false as a fallback.
            Delegate = "yes";
          };
        };
      };
    };
}

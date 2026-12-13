{
  flake.modules.nixos.nix-maintenance =
    { lib, ... }:
    {
      /*
        Store optimiser. It only hard-links byte-identical store files, and
        auto-optimise-store already links new paths at build time, so a pass
        is mostly a stat walk: files whose inode is already in
        /nix/store/.links are skipped without hashing. Weekly keeps the
        journal readable and leaves room for the rare pass that actually
        frees something (e.g. after a store rewrite).

        Lowered priority so it cannot compete with an interactive build.
        The service takes no store-wide lock, only temp roots, so it never
        blocks `nix build`.
      */
      nix.optimise = {
        automatic = true;
        dates = [ "Sun 04:00" ];
      };

      /*
        Upstream already sets Nice=19, CPUSchedulingPolicy=idle and
        IOSchedulingClass=idle on nix-optimise.service, so only the I/O
        weight needs lowering.
      */
      systemd.services.nix-optimise.serviceConfig.IOWeight = 10;

      /*
        freedpom's nix-daemon module sets `--keep 5 --keep-since 3d`. That
        collects direnv roots, so a project touched a few days ago loses its
        pinned devshell closure and the next `direnv reload` is a rebuild
        instead of a cache hit. Keep one root per project and a two-week
        window; generations still get pruned.
      */
      programs.nh.clean.extraArgs = lib.mkForce "--keep 10 --keep-since 14d --keep-one";

      /*
        Block-level dedupe across primarycrypt. One instance per filesystem:
        /home, /var, /etc and the store live on subvolumes of the same fs, so
        a second instance would be a bug. The store is mounted read-only, so
        bees skips it; nix already hard-links identical store files anyway.

        Compressed extents cap at 128K, which needs a 2-4x larger table than
        the uncompressed 128MB/TB rule, so this is sized for the compressed
        case. Sizing only affects hit rate, never correctness.
      */
      services.beesd.filesystems.primarycrypt = {
        spec = "/";
        hashTableSizeMB = 1024;
        extraOptions = [
          "--loadavg-target"
          "4.0"
          "--thread-factor"
          "0.5"
          "--throttle-factor"
          "1.0"
        ];
      };
    };
}

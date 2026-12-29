{
  flake.modules.nixos.desktop-network-tuning =
    { lib, ... }:
    {
      boot.kernel.sysctl = {
        "net.ipv4.tcp_mtu_probing" = lib.mkForce 1;
        "vm.vfs_cache_pressure" = 50;
        "vm.dirty_writeback_centisecs" = 1500;
        "vm.watermark_boost_factor" = 0;
        "vm.watermark_scale_factor" = 125;
        "net.ipv4.tcp_ecn" = 1;
        "net.ipv4.tcp_rfc1337" = 1;
        "net.core.rmem_max" = 4194304;
        "net.core.wmem_max" = 4194304;
        "net.ipv4.tcp_fastopen" = 3;
      };
    };
}

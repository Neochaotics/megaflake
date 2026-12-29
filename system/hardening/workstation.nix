{
  flake.modules.nixos.workstation-hardening =
    { lib, ... }:
    {
      nix-mineral.preset = [ "compatibility" ];

      /*
        Keep SMT and the normal CPU mitigations, drop PTI on AMD, and disable
        the memory-debug options that add boot and gaming overhead.
      */
      nix-mineral.settings.kernel = {
        cpu-mitigations = "smt-on";
        pti = false;
        slab-debug = false;
        zero-alloc = false;
        kfence = false;
        vdso32 = true;
      };

      security.sudo-rs.execWheelOnly = true;

      /*
        freedpom's ananicy sets this to false, nixpkgs keeps its own true
        default, and two equal-priority definitions conflict.
      */
      services.ananicy.settings.cgroup_realtime_workaround = lib.mkForce false;
    };
}

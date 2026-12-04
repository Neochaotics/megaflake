{
  flake.modules.nixos.boot-quiet =
    { lib, ... }:
    {
      /*
        Local boot-quiet. freedpom's version also sets boot.initrd.verbose,
        which nixpkgs-unstable removed with scripted stage 1.
      */
      boot.kernelParams = [
        "quiet"
        "rd.systemd.show_status=false"
        "rd.udev.log_level=3"
        "udev.log_priority=3"
      ];
      boot.consoleLogLevel = lib.mkDefault 0;
      systemd.settings.Manager.RebootWatchdogSec = "0";
    };
}

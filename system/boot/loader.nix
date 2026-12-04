{
  flake.modules.nixos.boot-loader-systemd =
    { lib, ... }:
    {
      /*
        Keep the host on systemd-boot. freedpom's boot-loader aspect uses limine
        and plymouth; this host has neither, and switching them is out of scope
        until a planned reinstall.
      */
      boot.loader = {
        grub.enable = lib.mkForce false;
        systemd-boot = {
          enable = true;
          editor = false;
          consoleMode = "auto";
          graceful = lib.mkDefault true;
          configurationLimit = 5;
        };
      };

      boot.plymouth.enable = lib.mkForce false;
      boot.initrd.includeDefaultModules = lib.mkDefault false;
    };
}

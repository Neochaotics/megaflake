{
  configurations.nixos.nodachi.module =
    {
      config,
      pkgs,
      ...
    }:
    {
      hardware.facter.reportPath = ./facter.json;

      freedpom.hardware.displays = {
        "DP-2" = {
          includeKernelParams = true;
          # Committed EDID; regenerate with `edid-dump hosts/buredo/nodachi/edid`.
          edid = ./edid/DP-2.bin;
          forceOn = true;
          resolution = {
            width = 2560;
            height = 1440;
          };
          framerate = 180;
          vrr = 3;
          # sRGB for SDR desktop; cm_auto_hdr still switches to HDR fullscreen.
          colorProfile = "srgb";
          colorDepth = 10;
          sdrBrightness = 1.2;
          sdrSaturation = 0.98;
          workspaces = [
            "1"
            "2"
            "3"
            "4"
          ];
        };
        "HDMI-A-1" = {
          edid = ./edid/HDMI-A-1.bin;
          resolution = {
            width = 1920;
            height = 1080;
          };
          framerate = 75;
          position = "auto-center-right";
          transform = 3;
          colorProfile = "srgb";
          workspaces = [
            "5"
            "6"
            "7"
            "8"
          ];
        };
      };

      boot = {
        kernelPackages = pkgs.linuxPackages_zen;
        # it87: motherboard sensor/fan chip. ryzen-smu was removed: it loads but
        # exposes no debugfs interface on this Raphael silicon.
        extraModulePackages = with config.boot.kernelPackages; [
          it87
        ];
        initrd.availableKernelModules = [
          "hid-generic"
          "usbhid"
        ];
        /*
          Kernel 7.3 splits the AMD Promontory 21 USB host driver out of
          xhci_pci. The keyboard's controller is 1022:43f7, so load it before
          the LUKS prompt.
        */
        initrd.kernelModules = [ "xhci_pci_prom21" ];
        kernelModules = [
          "it87"
          "xhci_pci_prom21"
        ];
        extraModprobeConfig = ''
          options it87 ignore_resource_conflict=1
        '';
        kernelParams = [
          "amd_iommu=on"
          "iommu=pt"
          "idle=nomwait"
          "pci=pcie_bus_perf"
          "transparent_hugepage=always"
          "amdgpu.hw_i2c=1"
          "nowatchdog"
          # Persist the WiFi regdomain so the 5GHz VR AP (ch149) starts without
          # an external hint.
          "cfg80211.ieee80211_regdom=US"
        ];
      };

      powerManagement = {
        enable = true;
        cpuFreqGovernor = "performance";
        scsiLinkPolicy = "max_performance";
      };

      services.udev.extraRules = ''
        # CTRL Keyboard (04d8:eed2)
        SUBSYSTEM=="usb", ATTR{idVendor}=="04d8", ATTR{idProduct}=="eed2", ATTR{power/control}="on", ATTR{power/autosuspend}="-1"

        # Razer Basilisk Ultimate Mouse (1532:0086)
        SUBSYSTEM=="usb", ATTR{idVendor}=="1532", ATTR{idProduct}=="0086", ATTR{power/control}="on", ATTR{power/autosuspend}="-1"

        # Grant serial and I2C nodes to the active local session. Permanent
        # group membership remains as a fallback for containers and headless use.
        SUBSYSTEM=="tty", KERNEL=="ttyUSB*", TAG+="uaccess"
        SUBSYSTEM=="tty", KERNEL=="ttyACM*", TAG+="uaccess"
        SUBSYSTEM=="i2c-dev", TAG+="uaccess"
      '';

      /*
        Chromium's WebHID opens the launcher's raw-HID interface as the login
        user. The rules grant the Keychron (3434:12b0) hidraw nodes to the
        active seat.
      */
      services.udev.packages = [ pkgs.keychron-udev-rules ];

      # Monitor brightness goes through the compiled tool and ddcutil; the
      # background ddccontrol daemon is not required.

      hardware = {
        cpu.amd.sev.enable = true;

        amdgpu = {
          opencl.enable = true;
          overdrive = {
            enable = true;
            ppfeaturemask = "0xffffffff";
          };
        };

        display.edid.enable = true;
        i2c.enable = true;
        wirelessRegulatoryDatabase = true;
      };
    };
}

{ inputs, ... }:
{
  configurations.nixos.nodachi.module =
    {
      lib,
      pkgs,
      ...
    }:
    {
      imports = [
        inputs.disko.nixosModules.disko
        inputs.hjem.nixosModules.default

        inputs.self.modules.nixos.boot-loader-systemd
        inputs.self.modules.nixos.boot-quiet
        inputs.self.modules.nixos.displays
        inputs.self.modules.nixos.dolphin-emu
        inputs.self.modules.nixos.fuc
        inputs.self.modules.nixos.lact
        inputs.self.modules.nixos.networkmanager
        inputs.self.modules.nixos.nix-maintenance
        inputs.self.modules.nixos.paseo
        inputs.self.modules.nixos.rocm
        inputs.self.modules.nixos.ssh-desktop
        inputs.self.modules.nixos.tcp-tuning
        inputs.self.modules.nixos.uutils
        inputs.self.modules.nixos.uwsm-session
        inputs.self.modules.nixos.webcam-controls

        inputs.freedpom.modules.nixos.ananicy
        inputs.freedpom.modules.nixos.desktop-hyprland-portal
        inputs.freedpom.modules.nixos.locale
        inputs.freedpom.modules.nixos.nix-daemon
        inputs.freedpom.modules.nixos.nix-mineral
        inputs.freedpom.modules.nixos.ntpd
        inputs.freedpom.modules.nixos.performance
        inputs.freedpom.modules.nixos.pipewire
        inputs.freedpom.modules.nixos.security-access
        inputs.freedpom.modules.nixos.steam
        inputs.freedpom.modules.nixos.vr
        inputs.freedpom.modules.nixos.vr-ap
        inputs.freedpom.modules.nixos.zram
      ];

      networking = {
        nameservers = [ "10.0.1.1" ];
        nat.externalInterface = "enp13s0";
      };

      services = {
        resolved.enable = true;
        # The router's static tenant answers are unsigned; nodachi trusts the
        # router for DNS and does not validate DNSSEC itself.
        resolved.settings.Resolve.DNSSEC = "no";
        netbird = {
          enable = true;
          ui.enable = true;
        };
        pipewire.socketActivation = false;
        uwsm-session = {
          enable = true;
          user = "quinno";
          compositor = "hyprland-uwsm.desktop";
        };
      };

      systemd = {
        user.services.wireplumber.wantedBy = [ "default.target" ];
        services.NetworkManager-wait-online.enable = false;
      };

      programs = {
        gamemode.settings = {
          general = {
            renice = 10;
            softrealtime = "auto";
          };
          custom = {
            start = "hyprctl notify 5 3000 0 'GameMode started'";
            end = "hyprctl notify 6 3000 0 'GameMode ended'";
          };
        };

        gamescope = {
          enableWsi = true;
          # Steam's bwrap sandbox cannot inherit the setcap wrapper.
          capSysNice = lib.mkForce false;
        };

        hyprland.withUWSM = true;

        obs-studio = {
          enable = true;
          enableVirtualCamera = true;
          plugins = with pkgs.obs-studio-plugins; [
            droidcam-obs
            obs-backgroundremoval
          ];
        };

        ssh.knownHosts."codeberg.org".publicKey =
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIVIC02vnjFyL+I4RHfvIGNtOgJMe769VTF1VR4EB3ZB";
      };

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

      freedpom = {
        hardware.rocm = {
          enable = true;
          renderUsers = [ "quinno" ];
        };

        /*
          The C615 is a UVC 1.0 device: the control values live in the camera,
          not the driver, so they reset on every replug. OBS also rewrites the
          power-line and exposure controls each time it opens the device.
        */
        hardware.webcamControls = {
          enable = true;
          deviceName = "HD Webcam C615";
          vendorId = "046d";
          productId = "082c";
          controls = [
            "power_line_frequency=2"
            "auto_exposure=3"
            "white_balance_automatic=1"
            "brightness=128"
            "contrast=32"
            "saturation=32"
            "sharpness=22"
          ];
        };

        services.paseo = {
          enable = true;
          user = "quinno";
          dataDir = "/home/quinno/.paseo";
          listenAddress = "127.0.0.1";
          port = 6767;
          relay = true;
        };
      };

      hjem = {
        clobberByDefault = true;
        users.quinno = {
          enable = true;
          user = "quinno";
          directory = "/home/quinno";
        };
        extraModules = [
          inputs.self.modules.hjem.nodachi
          inputs.hjem-rum.hjemModules.default

          inputs.self.modules.hjem.home
          inputs.self.modules.hjem.session
          inputs.self.modules.hjem.session-paths
          inputs.self.modules.hjem.xdg
          inputs.self.modules.hjem.fontconfig
          inputs.self.modules.hjem.pointer-cursor
          inputs.self.modules.hjem.bash
          inputs.self.modules.hjem.zsh
          inputs.self.modules.hjem.ssh-agent
          inputs.self.modules.hjem.firefox
          inputs.self.modules.hjem.firefox-search
          inputs.self.modules.hjem.eza
          inputs.self.modules.hjem.fzf
          inputs.self.modules.hjem.gitui
          inputs.self.modules.hjem.dolphin-emu
          inputs.self.modules.hjem.zoxide
          inputs.self.modules.hjem.yazi
          inputs.self.modules.hjem.waybar
          inputs.self.modules.hjem.hypridle
          inputs.self.modules.hjem.hyprsunset
          inputs.self.modules.hjem.desktop-hyprland

          inputs.freedpom.modules.hjem.opencode
          inputs.freedpom.modules.hjem.vr
        ];
        specialArgs = {
          inherit inputs;
          flib = inputs.self.flib;
        };
      };

      nixpkgs.flake.source = lib.mkForce null;
    };
}

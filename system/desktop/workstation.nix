{
  flake.modules.nixos.workstation-desktop =
    { lib, pkgs, ... }:
    {
      services = {
        pipewire.socketActivation = false;
        # Sunshine streams to the TV over the current network path. The
        # configuration is still managed through its web UI.
        sunshine = {
          enable = true;
          openFirewall = true;
          capSysAdmin = true;
        };
        uwsm-session = {
          enable = true;
          user = "quinno";
          compositor = "hyprland-uwsm.desktop";
        };
      };

      systemd.user.services.wireplumber.wantedBy = [ "default.target" ];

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
    };
}

{
  flake.modules.nixos.workstation-slices = _: {
    systemd.user.slices.gaming = {
      description = "Gaming applications";
      sliceConfig = {
        Slice = "app-graphical.slice";
        CPUWeight = 1000;
        IOWeight = 1000;
        MemoryAccounting = true;
      };
    };

    systemd.user.services = {
      pipewire.serviceConfig.Slice = "session-graphical.slice";
      pipewire-pulse.serviceConfig.Slice = "session-graphical.slice";
      wireplumber.serviceConfig.Slice = "session-graphical.slice";
      sunshine.serviceConfig.Slice = "background-graphical.slice";
      wivrn.serviceConfig.Slice = "background-graphical.slice";

      "xdg-desktop-portal".serviceConfig.Slice = "session-graphical.slice";
      "xdg-desktop-portal-hyprland".serviceConfig.Slice = "session-graphical.slice";
      "xdg-desktop-portal-gtk".serviceConfig.Slice = "session-graphical.slice";
      "xdg-document-portal".serviceConfig.Slice = "session-graphical.slice";
      "xdg-permission-store".serviceConfig.Slice = "session-graphical.slice";
    };
  };
}

{
  flake.modules.nixos.workstation-network =
    _:
    {
      networking = {
        nameservers = [ "10.0.1.1" ];
        nat.externalInterface = "enp13s0";
      };

      services = {
        resolved.enable = true;
        # The router's static tenant answers are unsigned. Keep validation off
        # until the private zone is declared with an explicit trust policy.
        resolved.settings.Resolve.DNSSEC = "no";
        netbird = {
          enable = true;
          ui.enable = true;
        };
      };

      systemd.services.NetworkManager-wait-online.enable = false;
    };
}

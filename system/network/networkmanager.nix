{
  flake.modules.nixos.networkmanager =
    { lib, ... }:
    {
      /*
        NetworkManager is the desktop exception to the fleet's networkd default:
        this host needs wifi selection, roaming, VPNs, and a GUI agent.
      */
      networking = {
        useNetworkd = lib.mkForce false;
        dhcpcd.enable = false;
        networkmanager = {
          enable = true;
          connectionConfig."ipv6.ip6-privacy" = 2;
          ethernet.macAddress = "random";
          wifi = {
            macAddress = "random";
            scanRandMacAddress = true;
          };
        };
      };
    };
}

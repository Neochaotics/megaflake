{
  flake.modules.nixos.workstation-network =
    { pkgs, ... }:
    {
      networking = {
        nameservers = [ "10.0.1.1" ];
        nat.externalInterface = "enp13s0";
        wireless.iwd.enable = true;
        firewall.extraCommands = ''
          ${pkgs.iptables}/bin/iptables -I FORWARD 1 -i wt0 -o wt0 -j DROP
          ${pkgs.iptables}/bin/iptables -I FORWARD 1 -i wt1 -o wt1 -j DROP
          ${pkgs.iptables}/bin/iptables -I FORWARD 1 -i wt0 -o wt1 -j DROP
          ${pkgs.iptables}/bin/iptables -I FORWARD 1 -i wt1 -o wt0 -j DROP
        '';
      };

      environment.systemPackages = [ pkgs.iwmenu ];

      services = {
        resolved.enable = true;
        resolved.settings.Resolve = {
          # Public validation stays in the router's Unbound. Allow signed
          # public responses to be checked locally while the router's
          # explicitly insecure `lan` and `mesh` zones can still resolve.
          DNSSEC = "allow-downgrade";
          FallbackDNS = [ ];
        };
        netbird = {
          enable = false;
          # Temporary: keep the per-client UI until the agenix setup keys are
          # provisioned and both clients are enrolled.
          ui.enable = true;
          clients = {
            buredo = {
              interface = "wt0";
              port = 51820;
              login = {
                enable = false;
                setupKeyFile = "/run/agenix/netbird-buredo-setup-key";
              };
            };
            bigmonkey = {
              interface = "wt1";
              port = 51821;
              login = {
                enable = false;
                setupKeyFile = "/run/agenix/netbird-bigmonkey-setup-key";
              };
            };
          };
        };
      };
    };
}

_: {
  flake.modules.nixos.fuc =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        fuc
      ];
    };
}

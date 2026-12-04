_:
{
  flake.modules.nixos.uutils =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        uutils-coreutils
      ];
    };
}

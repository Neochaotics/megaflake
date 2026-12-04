{
  flake.modules.nixos.rocm =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.freedpom.hardware.rocm;
    in
    {
      options.freedpom.hardware.rocm = {
        enable = lib.mkEnableOption "the ROCm runtime and diagnostics";

        renderUsers = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Users that may access /dev/kfd and the DRM render nodes.";
        };
      };

      config = lib.mkIf cfg.enable {
        hardware.graphics.extraPackages = with pkgs.rocmPackages; [
          clr
          rocm-runtime
          rocm-device-libs
          rocm-smi
        ];

        environment.systemPackages = with pkgs; [
          clinfo
          rocmPackages.rocminfo
          rocmPackages.rocm-runtime
          rocmPackages.rocm-smi
        ];

        users.users = lib.genAttrs cfg.renderUsers (_: {
          extraGroups = [ "render" ];
        });

        boot.kernelParams = [ "amdgpu.gpu_recovery=1" ];
      };
    };
}

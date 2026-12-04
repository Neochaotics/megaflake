{ pkgs, ... }:
{
  # AMD RX 6950 XT / gfx1030. Keep this module limited to the runtime and
  # diagnostics; PyTorch/Demucs live in a project devShell so the system closure
  # does not grow by several gigabytes.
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

  # /dev/kfd and the render nodes are group-accessible; ROCm compute does not
  # need root.
  users.users.quinno.extraGroups = [ "render" ];

  # Enable recovery after a GPU hang instead of requiring a reboot.
  boot.kernelParams = [ "amdgpu.gpu_recovery=1" ];
}

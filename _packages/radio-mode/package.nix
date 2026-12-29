{
  lib,
  buildGoModule,
  systemd,
  iproute2,
  iw,
  util-linux,
}:
buildGoModule {
  pname = "radio-mode";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
    "-X main.systemctlBin=${lib.getExe' systemd "systemctl"}"
    "-X main.ipBin=${lib.getExe' iproute2 "ip"}"
    "-X main.iwBin=${lib.getExe' iw "iw"}"
    "-X main.rfkillBin=${lib.getExe' util-linux "rfkill"}"
  ];

  meta = {
    description = "Switch the workstation Wi-Fi radio between off, station, and VR access point modes";
    license = lib.licenses.mit;
    mainProgram = "radio-mode";
  };
}

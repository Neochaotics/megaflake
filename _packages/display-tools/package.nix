{
  lib,
  buildGoModule,
  brightnessctl,
  ddcutil,
  i2c-tools,
  libdisplay-info,
}:
buildGoModule {
  pname = "display-tools";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  subPackages = [
    "cmd/edid-dump"
    "cmd/monitor-brightness"
  ];

  ldflags = [
    "-s"
    "-w"
    "-X main.ddcutilBin=${lib.getExe ddcutil}"
    "-X main.i2cTransferBin=${lib.getExe' i2c-tools "i2ctransfer"}"
    "-X main.edidDecodeBin=${lib.getExe' libdisplay-info "di-edid-decode"}"
    "-X main.brightnessctlBin=${lib.getExe brightnessctl}"
  ];

  meta = {
    description = "EDID dump and DDC monitor brightness tools";
    license = lib.licenses.mit;
    mainProgram = "monitor-brightness";
  };
}

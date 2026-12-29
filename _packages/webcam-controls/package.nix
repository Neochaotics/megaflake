{
  lib,
  buildGoModule,
  v4l-utils,
}:
buildGoModule {
  pname = "webcam-controls";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
    "-X main.v4l2ctlBin=${lib.getExe' v4l-utils "v4l2-ctl"}"
  ];

  meta = {
    description = "Reconcile UVC control values when a webcam appears";
    license = lib.licenses.mit;
    mainProgram = "webcam-controls";
  };
}

{
  lib,
  buildGoModule,
  glmark2,
  clpeak,
}:
buildGoModule {
  pname = "bench";
  version = "3.0.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
    "-X main.glmark2Bin=${glmark2}/bin/glmark2-gbm"
    "-X main.clpeakBin=${lib.getExe clpeak}"
  ];

  meta = {
    description = "GPU benchmark runner with structured summary for run-to-run comparison";
    license = lib.licenses.gpl3;
    mainProgram = "bench";
  };
}

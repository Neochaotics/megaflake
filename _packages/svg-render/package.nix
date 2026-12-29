{
  lib,
  buildGoModule,
  librsvg,
}:
buildGoModule {
  pname = "svg-render";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
    "-X main.rsvgConvertBin=${lib.getExe librsvg}"
  ];

  meta = {
    description = "Render an SVG to the derivation output without a shell";
    license = lib.licenses.mit;
    mainProgram = "svg-render";
  };
}

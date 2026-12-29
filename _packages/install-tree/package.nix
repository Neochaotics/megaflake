{
  lib,
  buildGoModule,
}:
buildGoModule {
  pname = "install-tree";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
  ];

  meta = {
    description = "Small build helper that creates directories and copies files without a shell";
    license = lib.licenses.mit;
    mainProgram = "install-tree";
  };
}

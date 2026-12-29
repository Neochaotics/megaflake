{
  lib,
  buildGoModule,
}:
buildGoModule {
  pname = "model-store-reconcile";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
  ];

  meta = {
    description = "Reconcile pinned models into the private model store";
    license = lib.licenses.mit;
    mainProgram = "model-store-reconcile";
  };
}

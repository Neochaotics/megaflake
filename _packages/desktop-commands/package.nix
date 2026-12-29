{
  lib,
  buildGoModule,
}:
buildGoModule {
  pname = "desktop-commands";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
  ];

  meta = {
    description = "Small session command helpers for Hyprland and hypridle";
    license = lib.licenses.mit;
    mainProgram = "desktop-command";
  };
}

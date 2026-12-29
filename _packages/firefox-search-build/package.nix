{
  lib,
  buildGoModule,
  mozlz4a,
}:
buildGoModule {
  pname = "firefox-search-build";
  version = "0.1.0";

  src = ./.;
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
    "-X main.mozlz4aBin=${lib.getExe mozlz4a}"
  ];

  meta = {
    description = "Build Firefox search.json.mozlz4 without a shell script";
    license = lib.licenses.mit;
    mainProgram = "firefox-search-build";
  };
}

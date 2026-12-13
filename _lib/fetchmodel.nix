/*
  fetchmodel: the model store's only interface.

  It returns a fixed-output derivation whose output is a directory with every
  file matched by `include` at the pinned revision. The Go downloader is an
  implementation detail (built here, never installed as a command); Nix
  performs the build, verifies the recursive tree hash and owns garbage
  collection of the private store.

  Usage:

    fetchmodel { name, repo, rev, hash, include ? [ "*.gguf" ] }

  `hash` is the recursive (NAR) sha256 of the tree. For a new model start with
  lib.fakeHash; the first build reports "got: sha256-…", pin that and rebuild.
*/
{ lib, pkgs }:

let
  builder = pkgs.buildGoModule {
    pname = "fetchmodel-builder";
    version = "0.2.0";

    src = ./fetchmodel;

    # No external dependencies: one static binary, which is also the only
    # build input the private model store has to carry.
    vendorHash = null;
    env.CGO_ENABLED = "0";
    ldflags = [
      "-s"
      "-w"
    ];
  };

  impureEnvVars = [
    "HF_TOKEN"
    "http_proxy"
    "https_proxy"
    "all_proxy"
    "no_proxy"
  ];

  mkFields =
    {
      name,
      repo,
      rev,
      hash,
      include ? [ "*.gguf" ],
    }:
    {
      inherit name;
      system = "x86_64-linux";
      builder = "${builder}/bin/fetchmodel";
      args = [
        repo
        rev
        (builtins.toJSON include)
      ];
      outputHash = hash;
      outputHashAlgo = "sha256";
      outputHashMode = "recursive";
      inherit impureEnvVars;
    };

  j = builtins.toJSON;
in
{
  inherit builder;

  fetch =
    args:
    let
      fields = mkFields args;
      include = args.include or [ "*.gguf" ];
    in
    {
      drv = derivation fields;

      # The same derivation rendered as source, for realisation inside the
      # private store (`nix build --expr`).
      expression = ''
        derivation {
          name = ${j args.name};
          system = "x86_64-linux";
          builder = ${j "${builder}/bin/fetchmodel"};
          args = [
            ${j args.repo}
            ${j args.rev}
            ${j (j include)}
          ];
          outputHash = ${j args.hash};
          outputHashAlgo = "sha256";
          outputHashMode = "recursive";
          impureEnvVars = [
            ${lib.concatMapStringsSep " " j impureEnvVars}
          ];
        }
      '';
    };
}

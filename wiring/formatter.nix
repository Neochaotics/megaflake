{
  inputs,
  ...
}:
{
  imports = [
    inputs.treefmt-nix.flakeModule
  ];

  perSystem = _: {
    treefmt = {
      flakeCheck = false;
      programs = {
        actionlint.enable = true;
        nixfmt.enable = true;
        deadnix.enable = true;
        mdformat.enable = true;
        shfmt.enable = true;
        shellcheck.enable = true;
        statix.enable = true;
      };
    };
  };
}

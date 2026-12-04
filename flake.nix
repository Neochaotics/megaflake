{
  description = "quinno's admin/dev machine, staged in freedpom's tree layout";

  nixConfig = {
    extra-substituters = [
      "https://cache.nixos.org"
      "https://hyprland.cachix.org"
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix.url = "github:numtide/treefmt-nix";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hjem-rum = {
      url = "github:snugnug/hjem-rum";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.hjem.follows = "hjem";
    };

    /*
      Hyprland 0.57 reads hypr/hyprland.lua. The hjem module renders it with
      nixpkgs' lib.generators.toLua. Pin the latest release; `main` is unstable.
    */
    hyprland.url = "github:hyprwm/Hyprland/v0.57.2";

    /*
      The freedpom nix-mineral aspect imports this module from the consuming
      flake's inputs, so it must stay declared here.
    */
    nix-mineral.url = "github:cynicsketch/nix-mineral";

    paseo.url = "github:getpaseo/paseo";

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    /*
      Temporary: the personal host still consumes the quest-l0 branch for the
      VR modules. Remove this input when the host moves to the reorg branch.
    */
    freedpom.url = "git+https://codeberg.org/FREEDPOM/flake.git?ref=quest-l0";

    packages = {
      url = "path:./_packages";
      flake = false;
    };
    lib = {
      url = "path:./_lib";
      flake = false;
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports =
        (import (inputs.freedpom.inputs.lib + "/import-tree.nix") {
          lib = inputs.nixpkgs.lib;
        })
          ./.;
    };
}

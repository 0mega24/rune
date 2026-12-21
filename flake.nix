# rune as a Nix package: the seed file is compiled in, so it is a package argument.
{
  description = "rune: picks a random entry from a compile-time seed file";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
      # `rune.override { seed = ./my-entries.txt; }` builds it with another seed.
      rune =
        {
          lib,
          rustPlatform,
          seed ? ./examples/entries.txt,
        }:
        rustPlatform.buildRustPackage {
          pname = "rune";
          version = "0.1.0";
          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./Cargo.toml
              ./Cargo.lock
              ./build.rs
              ./src
              ./examples
            ];
          };
          cargoLock.lockFile = ./Cargo.lock;
          SEED = seed;
          meta = {
            description = "Random pick from a compile-time seed file";
            license = lib.licenses.mit;
            mainProgram = "rune";
          };
        };
    in
    {
      packages = forAll (pkgs: {
        default = pkgs.callPackage rune { };
      });
      overlays.default = final: _: { rune = final.callPackage rune { }; };
      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.cargo
            pkgs.rustc
            pkgs.clippy
            pkgs.rustfmt
          ];
        };
      });
    };
}

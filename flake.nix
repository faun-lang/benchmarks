{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
  # The compiler measured: `nix flake update faun` moves to the newest.
  inputs.faun = {
    url = "github:faun-lang/faun";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  # Goose, whose benchmarks the collection measures beside its own programs.
  inputs.goose = {
    url = "github:aardappel/goose";
    flake = false;
  };

  outputs =
    {
      self,
      nixpkgs,
      faun,
      goose,
    }:
    let
      # The measurements read Linux's counters, and Faun's native target is
      # x86-64 Linux.
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      # Its tests are its own repo's to run.
      faunCompiler = faun.packages.${system}.default.overrideAttrs { doCheck = false; };
      # Goose has no package: its compiler is built as its README says, and
      # told where its standard library is kept.
      gooseCompiler = pkgs.stdenv.mkDerivation {
        pname = "goose";
        version = goose.shortRev;
        src = goose;
        nativeBuildInputs = [ pkgs.cmake ];
        # It would link itself statically, which the Nix store has no need of.
        postPatch = ''
          substituteInPlace CMakeLists.txt \
            --replace-fail " -static -static-libgcc -static-libstdc++" ""
        '';
        cmakeFlags = [
          "-DGOOSE_VERSION=${goose.shortRev}"
          "-DGOOSE_STDLIB_PATH=${placeholder "out"}/share/goose/stdlib"
        ];
        installPhase = ''
          install -Dm755 goose $out/bin/goose
          mkdir -p $out/share/goose
          cp -r ../stdlib $out/share/goose/stdlib
        '';
      };
      # The crates of every Rust program with a Cargo.lock, in one folder that
      # Cargo reads in place of crates.io, so builds need no network.
      cargoVendor = pkgs.symlinkJoin {
        name = "cargo-vendor";
        paths = map (lockFile: pkgs.rustPlatform.importCargoLock { inherit lockFile; }) (
          builtins.filter (path: baseNameOf path == "Cargo.lock") (
            pkgs.lib.filesystem.listFilesRecursive ./suites
          )
        );
      };
      # The page is coloured by tree-sitter, Faun by its own grammar.
      python = pkgs.python3.withPackages (python: [ python.tree-sitter ]);
      grammars = pkgs.linkFarm "grammars" {
        c = pkgs.tree-sitter-grammars.tree-sitter-c;
        rust = pkgs.tree-sitter-grammars.tree-sitter-rust;
        go = pkgs.tree-sitter-grammars.tree-sitter-go;
        faun = faun.packages.${system}.tree-sitter-faun;
      };
    in
    {
      devShells.${system} = {
        # What building the page takes, without the compilers.
        site = pkgs.mkShell {
          packages = [
            python
            pkgs.just
            pkgs.zola
          ];
          GRAMMARS = grammars;
        };
        # What counting a Faun compiler takes. `--override-input faun` gives it
        # another than the one the results are published for.
        history = pkgs.mkShell {
          packages = [
            python
            pkgs.just
            pkgs.valgrind
            faunCompiler
          ];
          hardeningDisable = [ "all" ];
          FAUN_COMMIT = faun.rev;
          FAUN_DATE = faun.lastModifiedDate;
        };
        default = pkgs.mkShell {
          GRAMMARS = grammars;
          packages = with pkgs; [
            just
            dprint
            fd
            ripgrep
            nixfmt
            python
            zola
            # The languages compared. C is the shell's own gcc.
            faunCompiler
            rustc
            rustfmt
            cargo
            go
            gooseCompiler
            # Libraries programs use, as METHODOLOGY.md allows.
            gmp
          ];
          CARGO_VENDOR = cargoVendor;
          # Nixpkgs' gcc turns on fortified calls, stack protectors and the like,
          # which a C compiler elsewhere would not, and which C alone would pay for.
          hardeningDisable = [ "all" ];
          FAUN_REVISION = faun.shortRev or "unknown";
        };
      };
    };
}

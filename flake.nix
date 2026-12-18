{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
  # The compilers that nixpkgs lacks come from their own repositories.
  # `nix flake update INPUT` moves one to its newest.
  inputs.faun = {
    url = "github:faun-lang/faun";
    inputs.nixpkgs.follows = "nixpkgs";
  };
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
      # The measurements read Linux's counters, and every language builds for
      # x86-64.
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      # A compiler's tests are its own repo's to run.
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
      # The page is coloured by tree-sitter, each language by the grammar its
      # entry in languages.toml names.
      python = pkgs.python3.withPackages (python: [ python.tree-sitter ]);
      grammars = pkgs.linkFarm "grammars" {
        c = pkgs.tree-sitter-grammars.tree-sitter-c;
        cpp = pkgs.tree-sitter-grammars.tree-sitter-cpp;
        rust = pkgs.tree-sitter-grammars.tree-sitter-rust;
        go = pkgs.tree-sitter-grammars.tree-sitter-go;
        zig = pkgs.tree-sitter-grammars.tree-sitter-zig;
        faun = faun.packages.${system}.tree-sitter-faun;
      };
    in
    {
      devShells.${system} = {
        # What building the page takes, without the compilers.
        site = pkgs.mkShell {
          packages = [
            python
            pkgs.zola
          ];
          GRAMMARS = grammars;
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
            # The languages compared. C and C++ are the shell's own gcc.
            rustc
            rustfmt
            cargo
            go
            zig
            gooseCompiler
            faunCompiler
            # Libraries programs use, as METHODOLOGY.md allows.
            gmp
          ];
          CARGO_VENDOR = cargoVendor;
          # Nixpkgs' gcc turns on fortified calls, stack protectors and the like,
          # which a C compiler elsewhere would not, and which C alone would pay for.
          hardeningDisable = [ "all" ];
          # Faun's compiler names no revision, which its `version` adds.
          FAUN_REVISION = faun.shortRev or "unknown";
        };
      };
    };
}

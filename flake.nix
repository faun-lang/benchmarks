{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
  # Zola 0.22 for the site: 0.23, in 26.11, changed its templates, and the
  # site's are written for 0.22.
  inputs.zola.url = "github:nixos/nixpkgs/nixos-26.05";
  # The compilers that nixpkgs lacks come from their own repositories.
  # `nix flake update INPUT` moves one to its newest.
  inputs.faun = {
    url = "github:faun-lang/faun";
    flake = false;
  };
  inputs.tree-sitter-faun = {
    url = "github:faun-lang/tree-sitter-faun";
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
      zola,
      faun,
      tree-sitter-faun,
      goose,
    }:
    let
      # The measurements read Linux's counters, and every language builds for
      # x86-64.
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      faunCompiler = pkgs.rustPlatform.buildRustPackage {
        pname = "faun";
        version = faun.shortRev or "unknown";
        src = faun;
        cargoLock.lockFile = "${faun}/Cargo.lock";
        # zstd-sys links the system's zstd, which it finds by pkg-config.
        nativeBuildInputs = [ pkgs.pkg-config ];
        buildInputs = [ pkgs.zstd ];
        # A compiler's tests are its own repo's to run.
        doCheck = false;
      };
      # Blood seals its standard library against the exact compiler bytes.
      # Patch the executable first, then build the store without further fixups.
      bloodCompiler = pkgs.stdenv.mkDerivation rec {
        pname = "blood";
        version = "0.0.19";
        src = pkgs.fetchurl {
          name = "blood-${version}.tar.gz";
          url = "https://codeload.github.com/anomalyco/blood/tar.gz/refs/tags/v${version}";
          hash = "sha256-PmPqE/XnLfEyY+czl1pydqqWhbd0oIBtpB1N91jMeFk=";
        };
        release = pkgs.fetchurl {
          url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-x86_64.tar.gz";
          hash = "sha256-HtnBoi8mpd4EkBoM0qxOXchvx03BFRIx0wzAH4ihucg=";
        };
        nativeBuildInputs = [ pkgs.patchelf ];
        BLOOD_CC = "${pkgs.clang}/bin/clang";
        dontBuild = true;
        dontFixup = true;
        installPhase = ''
          mkdir -p $out/bin $out/libexec/blood
          tar -xzf $release -C $out/libexec/blood blood
          compiler=$out/libexec/blood/blood
          patchelf --set-interpreter ${pkgs.stdenv.cc.bintools.dynamicLinker} \
            --set-rpath ${pkgs.glibc}/lib "$compiler"
          HOME=$TMPDIR "$compiler" build --std-store $out/libexec/blood/std-store
          ln -s "$compiler" $out/bin/blood
        '';
      };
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
      # The page is coloured by tree-sitter, each language by the grammar its
      # entry in languages.toml names.
      python = pkgs.python3.withPackages (python: [ python.tree-sitter ]);
      grammars = pkgs.linkFarm "grammars" {
        c = pkgs.tree-sitter-grammars.tree-sitter-c;
        cpp = pkgs.tree-sitter-grammars.tree-sitter-cpp;
        rust = pkgs.tree-sitter-grammars.tree-sitter-rust;
        go = pkgs.tree-sitter-grammars.tree-sitter-go;
        zig = pkgs.tree-sitter-grammars.tree-sitter-zig;
        faun = tree-sitter-faun.packages.${system}.default;
        # Goose keeps its grammar, parser generated, in its own repository.
        goose = pkgs.tree-sitter.buildGrammar {
          language = "goose";
          version = goose.shortRev;
          src = "${goose}/tree-sitter";
        };
      };
    in
    {
      devShells.${system} = {
        # What building the page takes, without the compilers.
        site = pkgs.mkShell {
          packages = [
            python
            zola.legacyPackages.${system}.zola
          ];
          GRAMMARS = grammars;
        };
        default = pkgs.mkShell {
          GRAMMARS = grammars;
          packages = with pkgs; [
            just
            fd
            ripgrep
            nixfmt
            python
            zola.legacyPackages.${system}.zola
            # The languages compared. C and C++ are the shell's own gcc.
            rustc
            rustfmt
            go
            zig
            gooseCompiler
            bloodCompiler
            faunCompiler
          ];
          # Nixpkgs' gcc turns on fortified calls, stack protectors and the like,
          # which a C compiler elsewhere would not, and which C alone would pay for.
          hardeningDisable = [ "all" ];
          # Pin Blood's backend without replacing the shell's C compiler.
          BLOOD_CC = "${pkgs.clang}/bin/clang";
          # Faun's compiler names no revision, which its `version` adds.
          FAUN_REVISION = faun.shortRev or "unknown";
        };
      };
    };
}

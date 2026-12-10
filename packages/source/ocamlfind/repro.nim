## findlib and `ocamlfind` built from the upstream release tarball.
##
## ocamlfind looks up installed OCaml libraries by their `META` files and
## drives the compilers with the right flags. The fetch pins the release
## tarball upstream publishes on download.camlcity.org. Upstream publishes
## no checksum for it; the SHA-256 below was computed over the downloaded
## bytes and matches the hash Nixpkgs records for the same file
## (`pkgs/development/tools/ocaml/findlib/default.nix`).
##
## findlib's `configure` is hand-written and takes `-bindir`, `-mandir`,
## `-sitelib` and `-config` instead of `--prefix`; it reads the compiler's
## settings from `ocamlc -config` and builds in the source tree. The paths
## follow opam's layout, which the catalog's dune and menhir recipes install
## into: libraries in `/usr/lib/<pkg>`, the configuration in
## `/usr/lib/findlib.conf`. As opam does, `-no-custom` keeps the bytecode
## `ocamlfind` a plain bytecode program and `-no-camlp4` skips camlp4.
## `-no-topfind` leaves out the toplevel `topfind` script, which upstream's
## install writes into the OCaml standard library directory, outside this
## package's prefix (Nixpkgs patches it into site-lib instead).
##
## Upstream builds bytecode with `make all` and native code with
## `make opt`, as separate goals. After configure, the recipe adds a
## `repro-world` goal to the generated `Makefile.config` that runs both in
## order, and makes it the build goal.
##
## After install, `findlib.conf` is rewritten for the `/usr` layout: its
## search path names `/usr/lib` and the compiler's `/usr/lib/ocaml`
## instead of the build machine's standard library, and it sets
## `ldconf="ignore"` as Nixpkgs' `ldconf.patch` does. OCaml 5.5 installs a
## relative `ld.conf`, which findlib 1.9.8 would otherwise warn about on
## every run and try to edit on `ocamlfind install`.
##
## Built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OcamlfindVersion* = "1.9.8"
  OcamlfindSourceUrl* =
    "https://download.camlcity.org/download/findlib-" & OcamlfindVersion &
      ".tar.gz"
  OcamlfindSourceHash* =
    "662c910f774e9fee3a19c4e057f380581ab2fc4ee52da4761304ac9c31b8869d"
  OcamlfindSourceRepository* = "https://github.com/ocaml/ocamlfind"
  OcamlfindConfigPath* = "/usr/lib/findlib.conf"
  OcamlfindConfigureOptions* = [
    "-bindir /usr/bin",
    "-mandir /usr/share/man",
    "-sitelib /usr/lib",
    "-config " & OcamlfindConfigPath,
    "-no-custom",
    "-no-camlp4",
    "-no-topfind",
  ]
  OcamlfindBuildGoal* = "repro-world"
  OcamlfindPostConfigure* =
    "printf '\\n.PHONY: repro-world\\nrepro-world:\\n\\t$(MAKE) all\\n\\t$(MAKE) opt\\n' >> Makefile.config"
  OcamlfindMakeVars* = [
    ".DEFAULT_GOAL=" & OcamlfindBuildGoal,
  ]
  OcamlfindPostInstall* =
    "printf '" & "destdir=\"/usr/lib\"\\npath=\"/usr/lib:/usr/lib/ocaml\"\\nldconf=\"ignore\"\\n" &
      "' > \"$REPRO_AUTOTOOLS_INSTALL_ROOT" & OcamlfindConfigPath & "\""
  OcamlfindNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "ocaml >=4.08",
    "sed",
    "grep",
  ]

package ocamlfindSource:
  versions:
    "1.9.8":
      sourceRevision = "findlib-" & OcamlfindVersion
      sourceUrl = OcamlfindSourceUrl
      sourceRepository = OcamlfindSourceRepository

  fetch:
    url: OcamlfindSourceUrl
    sha256: OcamlfindSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## `ocamlopt` links `ocamlfind_opt` through the C toolchain.
    "gcc >=11"
    ## configure reads `ocamlc -where` and `ocamlc -config`; the build
    ## compiles with ocamlc and ocamlopt.
    "ocaml >=4.08"
    ## configure and the Makefiles filter templates with sed; configure
    ## greps `ocamlc -config`.
    "sed"
    "grep"

  buildDeps:
    discard

  config:
    discard

  executable ocamlfind:
    discard

  build:
    setCurrentOwningPackageOverride("ocamlfindSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        prefixFlagFormat = "",
        configureOptions = @OcamlfindConfigureOptions,
        postConfigureCommands = @[OcamlfindPostConfigure],
        makeVars = @OcamlfindMakeVars,
        postInstallCommands = @[OcamlfindPostInstall],
        configureOutputFiles = @["Makefile.config"])
      discard pkg.executable("ocamlfind")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `ocamlfind` drives the compilers it was configured against.
    "ocaml >=4.08"

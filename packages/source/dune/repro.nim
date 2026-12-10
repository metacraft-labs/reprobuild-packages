## dune built from its upstream release tarball.
##
## dune is the build system most OCaml projects use; the catalog's menhir
## recipe builds with it. The fetch pins upstream's release asset
## `dune-3.25.0.tbz`. Its SHA-256 is the one opam-repository publishes in
## `packages/dune/dune.3.25.0/opam`, and it matches the bytes downloaded
## from the release.
##
## dune bootstraps itself with nothing but the OCaml compiler: upstream's
## `release` target runs `ocaml boot/bootstrap.ml` to build a minimal
## `_boot/dune.exe`, which then builds `dune.install` under the
## `dune-bootstrap` profile. `install` hands `PREFIX` and `DESTDIR` to
## `dune install`, which puts the libraries in opam's layout, `usr/lib/<pkg>`,
## the layout the catalog's other OCaml recipes share. The Makefile's default goal only prints
## help, so the build step names `release` as the goal. The C compiler
## builds the bundled C stubs; dune takes it from `ocamlc -config`.
##
## As in Nixpkgs (`pkgs/by-name/du/dune/package.nix`: `buildFlags =
## ["release"]`, a `PREFIX` install flag, `./configure` not run),
## the optional `./configure` is skipped, so the binary keeps no build-time
## install paths and stays relocatable. Spack has no dune package. Man
## pages and documentation go under `share/man` and `share/doc` rather than
## dune's defaults, `<prefix>/man` and `<prefix>/doc`.
##
## Built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DuneVersion* = "3.25.0"
  DuneSourceUrl* =
    "https://github.com/ocaml/dune/releases/download/" & DuneVersion &
      "/dune-" & DuneVersion & ".tbz"
  DuneSourceHash* =
    "1d706779fa8405769a1ae667e4baaf4220ed87ec9d8be9d4fea0cf75bd79013b"
  DuneSourceRepository* = "https://github.com/ocaml/dune"
  DuneMakeVars* = [
    ## The Makefile's `.DEFAULT_GOAL` is `help`; build the release instead.
    ".DEFAULT_GOAL=release",
    "PREFIX=/usr",
  ]
  DuneInstallVars* = [
    "INSTALL_ARGS=$(PREFIX_ARG) --mandir /usr/share/man --docdir /usr/share/doc $(DESTDIR_ARG)",
  ]
  DuneNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "ocaml >=4.14",
    "bzip2",
  ]

package duneSource:
  versions:
    "3.25.0":
      sourceRevision = DuneVersion
      sourceUrl = DuneSourceUrl
      sourceRepository = DuneSourceRepository

  fetch:
    url: DuneSourceUrl
    sha256: DuneSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## The bundled C stubs (lmdb, libev, blake3, ...).
    "gcc >=11"
    ## `boot/bootstrap.ml` needs OCaml 4.14 or later to build dune natively.
    "ocaml >=4.14"
    ## The release asset is a bzip2-compressed tarball.
    "bzip2"

  buildDeps:
    discard

  config:
    discard

  executable dune:
    discard

  build:
    setCurrentOwningPackageOverride("duneSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = @DuneMakeVars,
        installMakeVars = @DuneInstallVars)
      discard pkg.executable("dune")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

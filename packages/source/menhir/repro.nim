## Menhir built from its upstream release tag archive.
##
## Menhir is the LR(1) parser generator most OCaml grammars are written for.
## Upstream tags each release on Inria's GitLab and publishes no other
## release asset, so the fetch pins the archive GitLab serves for the tag,
## the URL opam-repository records for `menhir.20260209`. opam-repository
## publishes only MD5 and SHA-512 for it; the SHA-256 below was computed
## over the downloaded bytes, whose SHA-512 matches the published one.
##
## Menhir builds with dune alone: its stage-1 generator is built with
## ocamlyacc and ocamllex, and builds the stage-2 `menhir`. Its vendored
## `fix`, `pprint` and `bitsets` libraries need nothing else. One dune
## invocation builds all five opam packages of the tag, because `-p menhir`
## alone expects menhirLib, menhirSdk, menhirCST and menhirGLR installed;
## `coq-menhirlib` is a separate Rocq library and is left out. The steps
## run in the extracted source (`-p` is dune's release mode, rooted at the
## current directory), and dune builds into `$out` (`--build-dir`), so the
## extracted source stays read-only.
##
## Nixpkgs (`pkgs/development/ocaml-modules/menhir/`) splits the same tag
## into menhirLib, menhirSdk, menhirGLR and menhir derivations and patches
## the runtime library path that `--suggest-menhirLib` prints to its store
## path. This recipe keeps the libraries in one package in opam's layout,
## `lib/menhirLib` beside `bin/menhir`, which is where upstream's
## `Installation.libdir` looks, so no patch is needed. Spack has no menhir
## package.
##
## Built in the cloud sandbox (V2).

import repro_project_dsl

const
  MenhirVersion* = "20260209"
  MenhirSourceUrl* =
    "https://gitlab.inria.fr/fpottier/menhir/-/archive/" & MenhirVersion &
      "/archive.tar.gz"
  MenhirSourceHash* =
    "69f0414b047d1d5b3507eb8277cd328a60d430bdff51de912b47adb2c25de4f3"
  MenhirSourceRepository* = "https://gitlab.inria.fr/fpottier/menhir"
  MenhirDunePackages* = [
    "menhirLib",
    "menhirSdk",
    "menhirCST",
    "menhirGLR",
    "menhir",
  ]
  MenhirNativeBuildDeps* = [
    "ocaml >=4.08",
    "dune >=2.8",
    "gcc >=11",
  ]

package menhirSource:
  versions:
    "20260209":
      sourceRevision = MenhirVersion
      sourceUrl = MenhirSourceUrl
      sourceRepository = MenhirSourceRepository

  fetch:
    url: MenhirSourceUrl
    sha256: MenhirSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## ocamlc/ocamlopt, ocamllex and ocamlyacc; every package of the tag
    ## needs OCaml 4.08 or later.
    "ocaml >=4.08"
    ## `dune-project` declares `(lang dune 2.8)`.
    "dune >=2.8"
    ## `ocamlopt` links the native executables and plugins through the C
    ## toolchain the compiler was configured with.
    "gcc >=11"

  executable menhir:
    build:
      shell "dune build --build-dir $out/.dune-build -p menhirLib,menhirSdk,menhirCST,menhirGLR,menhir"
      shell "dune install --root . --build-dir $out/.dune-build --prefix $out --mandir $out/share/man --docdir $out/share/doc menhirLib menhirSdk menhirCST menhirGLR menhir"
      shell "rm -rf $out/.dune-build"
      shell "$out/bin/menhir --version"

  runtimeDeps:
    discard

## The OCaml compiler built from its upstream release tarball.
##
## `ocaml` is the identity reprobuild's standard library already declares
## (with Windows archives only); this recipe is its Linux source
## realization, and the catalog's dune, ocamlfind, menhir and opam recipes
## build with it. The fetch pins upstream's release asset
## `ocaml-5.5.2.tar.gz`. Its SHA-256 is the one opam-repository publishes in
## `packages/ocaml-compiler/ocaml-compiler.5.5.2/opam`, and it matches the
## bytes downloaded from the release.
##
## OCaml's `configure` is Autoconf-generated, but the build runs in the
## source tree. The default goal builds `world.opt` (bytecode and native
## compilers, tools and libraries); `install` installs all of it.
##
## Options follow the compilers opam itself builds, for an install that
## moves with its prefix: `--with-relative-libdir` finds the standard
## library at `../lib/ocaml` from the compiler, and `--enable-runtime-search`
## lets the installed bytecode programs find `ocamlrun` beside them.
## `--without-zstd` turns compressed compilation artefacts off whatever the
## host carries, as Spack does (Nixpkgs passes no zstd either).
##
## `config:` offers the two Nixpkgs override switches that still apply to
## OCaml 5 (`flambdaSupport`, `framePointerSupport`), off by default as
## there. The others (`spaceTimeSupport`, `unsafeStringSupport`,
## `noNakedPointers`) only exist before OCaml 5, and Spack's
## `force-safe-string` variant is the only behaviour OCaml 5 has.
##
## Built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OcamlVersion* = "5.5.2"
  OcamlSourceUrl* =
    "https://github.com/ocaml/ocaml/releases/download/" & OcamlVersion &
      "/ocaml-" & OcamlVersion & ".tar.gz"
  OcamlSourceHash* =
    "bb3ffef5e4fce4f04915b9f254f570663311e1f227fd669aa87a5ef7de9a1523"
  OcamlSourceRepository* = "https://github.com/ocaml/ocaml"
  OcamlConfigureOptions* = [
    "--with-relative-libdir",
    "--enable-runtime-search",
    "--without-zstd",
  ]
  OcamlFlambdaOption* = "--enable-flambda"
  OcamlFramePointersOption* = "--enable-frame-pointers"
  OcamlNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "sed",
    "grep",
    "diff",
    "cmp",
  ]
  OcamlExecutables* = [
    "ocaml",
    "ocamlc",
    "ocamlopt",
    "ocamldep",
    "ocamllex",
    "ocamlyacc",
    "ocamlrun",
  ]

proc ocamlConfigureOptions*(flambda, framePointers: bool): seq[string] =
  result = @OcamlConfigureOptions
  if flambda:
    result.add(OcamlFlambdaOption)
  if framePointers:
    result.add(OcamlFramePointersOption)

package ocamlSource:
  versions:
    "5.5.2":
      sourceRevision = OcamlVersion
      sourceUrl = OcamlSourceUrl
      sourceRepository = OcamlSourceRepository

  fetch:
    url: OcamlSourceUrl
    sha256: OcamlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## The runtime is C, and `ocamlopt` assembles and links through the C
    ## toolchain it was configured with.
    "gcc >=11"
    ## configure, config.status and the Makefiles filter and compare files
    ## with these; an action sees only the tools its recipe declares.
    "awk"
    "sed"
    "grep"
    "diff"
    "cmp"

  buildDeps:
    discard

  config:
    ## Build the flambda optimiser into `ocamlopt` (Nixpkgs
    ## `flambdaSupport`). Off by default.
    flambda: bool = false

    ## Keep frame pointers in the runtime and in generated code, for
    ## profilers (Nixpkgs `framePointerSupport`). Off by default.
    framePointers: bool = false

  executable ocaml:
    ## The toplevel.
    discard

  executable ocamlc:
    ## The bytecode compiler.
    discard

  executable ocamlopt:
    ## The native-code compiler.
    discard

  executable ocamldep:
    discard

  executable ocamllex:
    discard

  executable ocamlyacc:
    discard

  executable ocamlrun:
    ## The bytecode interpreter.
    discard

  build:
    setCurrentOwningPackageOverride("ocamlSource")
    try:
      let opts = ocamlConfigureOptions(
        readConfigurable[bool]("package.ocamlSource.flambda", false),
        readConfigurable[bool]("package.ocamlSource.framePointers", false))
      ## OCaml builds in its source tree; configure writes
      ## `Makefile.config` and `Makefile.build_config` beside the sources.
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = opts,
        configureOutputFiles = @["Makefile.config", "Makefile.build_config"])
      for name in OcamlExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

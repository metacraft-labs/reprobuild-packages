## opam built from upstream's `opam-full` release tarball.
##
## `opam-full-2.6.1.tar.gz` carries opam's sources and, under
## `src_ext/archives`, every library it depends on (and a dune), so
## `--with-vendored-deps` builds it with no network and no opam repository.
## Upstream publishes a detached signature but no digest for the tarball;
## the SHA-256 below was computed over the downloaded bytes and matches the
## hash Nixpkgs records for the same file (`pkgs/by-name/op/opam/package.nix`).
##
## `configure` is Autoconf-generated and unpacks and patches the vendored
## archives into `src_ext/` in the source tree, so the build runs there.
## `--without-dune` builds the vendored dune even when the host has one, so
## the result does not depend on whether a dune is on PATH. The top-level
## Makefile is `.NOTPARALLEL` (Spack builds it with `parallel=False`).
## `install` runs the freshly built `opam-installer` with `DESTDIR`.
##
## `config:` offers the CUDF solver choice: `mccs` (default on, as Nixpkgs'
## `--with-mccs`) links the C++ mccs solver; off, opam uses only its
## built-in 0install-based solver and the build needs no C++ compiler.
## Spack's `sandbox` and `user` variants only change what `opam init` does
## after install, which a package build does not run: sandboxing is chosen
## at `opam init`, which uses bubblewrap on Linux, and
## `opam init --disable-sandboxing` is the option on a host without it.
## Nixpkgs' `opam-shebangs.patch` only applies on NixOS and is not taken.
##
## Built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpamVersion* = "2.6.1"
  OpamSourceUrl* =
    "https://github.com/ocaml/opam/releases/download/" & OpamVersion &
      "/opam-full-" & OpamVersion & ".tar.gz"
  OpamSourceHash* =
    "ebbaffa4192e69d612d2c1a5fc5a15b32730322d7e34bc4456ad4076bb987007"
  OpamSourceRepository* = "https://github.com/ocaml/opam"
  OpamConfigureOptions* = [
    "--with-vendored-deps",
    "--without-dune",
  ]
  OpamMccsOption* = "--with-mccs"
  OpamNoMccsOption* = "--without-mccs"
  OpamNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "ocaml >=4.11",
    "patch",
    "tar",
    "gzip",
    "bzip2",
    "awk",
    "sed",
    "grep",
    "diff",
    "cmp",
  ]

proc opamConfigureOptions*(mccs: bool): seq[string] =
  result = @OpamConfigureOptions
  result.add(if mccs: OpamMccsOption else: OpamNoMccsOption)

package opamSource:
  versions:
    "2.6.1":
      sourceRevision = OpamVersion
      sourceUrl = OpamSourceUrl
      sourceRepository = OpamSourceRepository

  fetch:
    url: OpamSourceUrl
    sha256: OpamSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## C stubs, and the C++ mccs solver when `mccs` is on.
    "gcc >=11"
    ## configure's `MIN_OCAML_VERSION`.
    "ocaml >=4.11"
    ## configure unpacks the vendored archives (gzip and bzip2 tarballs)
    ## and applies upstream's patches to the vendored `re`.
    "patch"
    "tar"
    "gzip"
    "bzip2"
    ## configure and config.status filter and compare files with these.
    "awk"
    "sed"
    "grep"
    "diff"
    "cmp"

  buildDeps:
    discard

  config:
    ## Link the mccs CUDF solver (Nixpkgs `--with-mccs`). On by default.
    mccs: bool = true

  executable opam:
    discard

  executable `opam-installer`:
    discard

  build:
    setCurrentOwningPackageOverride("opamSource")
    try:
      let opts = opamConfigureOptions(
        readConfigurable[bool]("package.opamSource.mccs", true))
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = opts,
        makeJobs = 1,
        configureOutputFiles = @["Makefile.config"])
      discard pkg.executable("opam")
      discard pkg.executable("opam-installer")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## opam downloads, unpacks and patches package sources at run time.
    "curl"
    "tar"
    "patch"

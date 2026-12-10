## fio built from its upstream 3.43 release.
##
## fio, the flexible I/O tester, runs storage benchmarks and stress tests
## described by job files or command-line options: sequential or random
## reads and writes through many I/O engines, with per-job latency,
## bandwidth and IOPS reports.
##
## Upstream publishes release tarballs on brick.kernel.dk with detached
## OpenPGP signatures and an MD5-only `MD5SUMS` list, but no SHA-256. The
## SHA-256 below was computed from bytes downloaded here. Those bytes match
## upstream's MD5 for `fio-3.43.tar.bz2` and the SHA-512 in Fedora's source
## record for fio 3.43, and the signature verifies against the release
## signing key Jens Axboe publishes in kernel.org's pgpkeys repository. The
## tarball is `git archive` output of the signed `fio-3.43` tag.
##
## Status: built in the cloud sandbox (V2).
##
## fio's `configure` is a hand-written shell script, not Autoconf: it writes
## `config-host.mak` and `config-host.h` into the directory it runs in, and
## the Makefile builds in that same tree. As in the iproute2 recipe, it runs
## in the source tree first, and the configured tree is then copied into the
## build directory. The flags follow Nixpkgs (`pkgs/by-name/fi/fio`) and
## Spack (`fio`): `--disable-native` keeps `-march=native` out of the build.
## The probes that would link a library the recipe does not declare (NUMA,
## RDMA, Ceph, HTTP, GlusterFS, PMDK, libzbc, xNVMe, ISA-L, libblkio,
## tcmalloc, libnfs, DAOS) and the lex/yacc arithmetic parser are switched
## off explicitly, so what the build machine happens to have cannot change
## the result.
##
## fio has no switch for libaio or zlib; it probes both with test compiles
## and links each one it finds. The recipe declares both, runs configure
## with `libaio=yes`, which makes a missing libaio an error, and checks
## afterwards that `config-host.mak` enabled zlib as well.
##
## Options not mirrored: Nixpkgs' `withLibnbd` (on for Linux) needs libnbd
## and its `withGnuplot` wraps the plotting scripts with gnuplot; Spack's
## `gui` needs GTK 2, `doc` needs Sphinx and `daos` needs DAOS. The catalog
## has none of those. Spack's `libaio` variant (off by default) only drops
## the dependency, and the libaio engine is part of what this recipe builds,
## as in Nixpkgs on Linux. Nixpkgs carries one patch, a musl build fix that
## is already part of 3.43.
##
## `make install` installs `fio` and its helper programs and, as upstream
## ships them, the plotting and log-parsing scripts; those scripts need
## python3, bash or gnuplot at run time, which this recipe does not declare.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FioVersion* = "3.43"
  FioSourceUrl* =
    "https://brick.kernel.dk/snaps/fio-" & FioVersion & ".tar.bz2"
  FioSourceHash* =
    "5e74e333f47fd4f311599b57c7c846b3a9f4f6b00411cbe7103791ad7e484c23"
  FioSourceRepository* = "https://git.kernel.org/pub/scm/linux/kernel/git/axboe/fio.git"
  FioConfigureOptions* = [
    "--prefix=/usr",
    "--disable-native",
    "--disable-numa",
    "--disable-rdma",
    "--disable-rados",
    "--disable-rbd",
    "--disable-http",
    "--disable-gfapi",
    "--disable-pmem",
    "--disable-libzbc",
    "--disable-xnvme",
    "--disable-isal",
    "--disable-isal64",
    "--disable-libblkio",
    "--disable-tcmalloc",
    "--disable-libnfs",
    "--disable-dfs",
    "--disable-lex",
  ]
  FioRequiredFeatures* = [
    "CONFIG_LIBAIO",
    "CONFIG_ZLIB",
  ]
  FioNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "coreutils",
    "sed",
    "grep",
  ]
  FioBuildDeps* = [
    "libaio",
    "zlib",
  ]

proc fioSourcePatches*(): seq[string] =
  ## Configure in the source tree, then insist on the declared libraries.
  var configure = "(cd src && libaio=yes ./configure"
  for option in FioConfigureOptions:
    configure.add(" " & option)
  configure.add(")")
  result.add(configure)
  for feature in FioRequiredFeatures:
    result.add("grep -qx '" & feature & "=y' src/config-host.mak")

package fioSource:
  versions:
    "3.43":
      sourceRevision = "fio-" & FioVersion
      sourceUrl = FioSourceUrl
      sourceRepository = FioSourceRepository

  fetch:
    url: FioSourceUrl
    sha256: FioSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure runs uname, expr, tr, cut, dirname and printf, plus sed and
    ## grep; `make install` copies with `install`.
    "coreutils"
    "sed"
    "grep"

  buildDeps:
    ## The libaio I/O engine.
    "libaio"
    ## Compressed I/O logs and the `fio-dedupe` helper.
    "zlib"

  config:
    discard

  executable fio:
    ## `/usr/bin/fio`, with `fio-genzipf`, `fio-btrace2fio`,
    ## `fio-verify-state`, `fio-dedupe` and the upstream scripts beside it,
    ## the manual pages, and the gnuplot templates under `share/fio`.
    discard

  build:
    setCurrentOwningPackageOverride("fioSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        prefixFlagFormat = "",
        skipConfigure = true,
        srcPatches = fioSourcePatches())
      discard pkg.executable("fio")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libaio"
    "zlib"

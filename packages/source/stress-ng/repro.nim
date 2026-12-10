## stress-ng built from its upstream 0.22.03 release.
##
## stress-ng loads a machine through more than 390 stress tests (CPU, caches,
## memory, file systems, scheduler, system calls and more) and reports
## throughput metrics for each, as a stress test or a quick benchmark.
##
## Upstream tags releases on GitHub and publishes no tarball or checksum of
## its own. GitHub's archive host did not answer from the sandbox this recipe
## was written in, so the fetch pins Debian's `stress-ng_0.22.03.orig.tar.xz`
## at snapshot.debian.org. The upstream author maintains the Debian package,
## and the tarball is his `make dist` output: every file is byte-identical to
## the `V0.22.03` tag tree, which additionally holds only `.gitignore`,
## `.mailmap` and `debian/`. The SHA-256 below was computed from bytes
## downloaded here; it matches the Checksums-Sha256 entry of Debian's
## `stress-ng_0.22.03-1.dsc`.
##
## Status: built in the cloud sandbox (V2).
##
## The project builds with a plain Makefile. Its first make run probes the
## toolchain and the optional libraries into `configs/` and `config.h`, so
## the build runs in a copy of the tree and no configure step exists.
## Every optional library probe is switched off by emptying its `LIB_*`
## variable, the opt-out upstream documents in its README, so the command
## links only against the C runtime (libc, libm, libpthread, librt,
## libatomic) whatever happens to be installed on the build machine. This
## deviates from Nixpkgs (`pkgs/by-name/st/stress-ng/package.nix`), which
## links judy, libbsd, zlib, attr, keyutils, libaio, libapparmor, libcap,
## lksctp-tools, libglvnd and libgbm; the stressors that need those libraries
## report themselves as not implemented. The install paths are the
## `BINDIR`, `MANDIR`, `JOBDIR` and `BASHDIR` Nixpkgs passes, here under
## `/usr`. Nixpkgs' `postPatch` undefines `HAVE_STRLCAT`/`HAVE_STRLCPY`,
## which no 0.22.03 source uses any more, so it is not carried. Nixpkgs offers
## no override arguments and Spack no variants, so this recipe has no build
## options.
##
## `config.h` is assembled with `sort` and compiled into the binary (as
## `stress-ng --config` shows), so the build runs with `LC_ALL=C`.
##
## The command links GCC's `libatomic`, so it needs the compiler's runtime
## libraries at run time.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  StressNgVersion* = "0.22.03"
  StressNgSourceUrl* =
    "https://snapshot.debian.org/archive/debian/20261208T203211Z/pool/main/" &
      "s/stress-ng/stress-ng_" & StressNgVersion & ".orig.tar.xz"
  StressNgSourceHash* =
    "67c80462d9f3165350a9dd3614e251d1a623a7d05a39fcf2a3c2d14dcf1957e3"
  StressNgSourceRepository* = "https://github.com/ColinIanKing/stress-ng"
  StressNgInstallVars* = [
    "BINDIR=/usr/bin",
    "MANDIR=/usr/share/man/man1",
    "JOBDIR=/usr/share/stress-ng/example-jobs",
    "BASHDIR=/usr/share/bash-completion/completions",
  ]
  ## Every `LIB_*` probe `Makefile.config` lets a build empty.
  StressNgDisabledLibraries* = [
    "ACL", "AIO", "APPARMOR", "BSD", "CRYPT", "EGL", "GBM", "GENL", "GLES2",
    "GMP", "IPSEC_MB", "JPEG", "JUDY", "KMOD", "LZMA", "MD", "MPFR", "NL",
    "SCTP", "XXHASH", "Z",
  ]
  StressNgNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "coreutils",
    "sed",
    "grep",
    "awk",
    "gzip",
  ]

proc stressNgMakeVars*(): seq[string] =
  ## The make command-line assignments shared by the build and install runs.
  result = @StressNgInstallVars
  for library in StressNgDisabledLibraries:
    result.add("LIB_" & library & "=")

package stressNgSource:
  versions:
    "0.22.03":
      sourceRevision = "V" & StressNgVersion
      sourceUrl = StressNgSourceUrl
      sourceRepository = StressNgSourceRepository

  fetch:
    url: StressNgSourceUrl
    sha256: StressNgSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The feature probes and `config.h` assembly run mktemp, od, cut, tr,
    ## sort, uniq, wc, cat, touch, tail and uname, plus sed, grep and awk.
    "coreutils"
    "sed"
    "grep"
    "awk"
    ## The manual page is installed compressed with `gzip -n`.
    "gzip"

  buildDeps:
    discard

  config:
    discard

  executable `stress-ng`:
    ## `/usr/bin/stress-ng`, with its manual page, the example job files
    ## under `share/stress-ng/example-jobs` and a bash completion.
    discard

  build:
    setCurrentOwningPackageOverride("stressNgSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = stressNgMakeVars(),
        skipConfigure = true,
        extraEnv = @[("LC_ALL", "C")])
      discard pkg.executable("stress-ng")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

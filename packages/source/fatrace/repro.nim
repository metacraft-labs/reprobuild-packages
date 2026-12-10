## fatrace built from its upstream tagged source.
##
## fatrace reports file access events (open, read, write, create, delete,
## rename) from every process on the system through the kernel's fanotify
## interface, which is how one finds what keeps touching a file or waking a
## disk. It needs CAP_SYS_ADMIN to run and Linux 5.17 or newer (or a stable
## kernel since 5.15.154 or 5.10.220).
##
## Upstream publishes no release assets, only tags, so the fetch pins the
## GitHub tag archive. Its SHA-256 is the one Debian records for the
## unmodified `fatrace_0.20.0.orig.tar.gz` in `fatrace_0.20.0-1.dsc`; the
## bytes downloaded from Debian hash to it, and are byte-identical to
## `git archive --prefix=fatrace-0.20.0/ 0.20.0 | gzip -n` of the upstream
## tag, which is how GitHub produces the archive.
##
## The project ships a plain Makefile and no configure step. Its default
## target builds `fatrace` and three small test helpers; `install` places
## `fatrace` and `power-usage-report` under `sbin` and `fatrace.8`. Nixpkgs
## (`pkgs/by-name/fa/fatrace`) and Debian build it the same way, with only
## `PREFIX` set and upstream's default CFLAGS (which include `-Werror`).
## `power-usage-report` is a Python 3 helper that runs `fatrace` beside
## `powertop`, which it finds through `which`. Nixpkgs adds python3 and
## `which` to the build so that the helper's interpreter and that lookup
## resolve inside the store. The catalog has no `which`, and the helper
## needs `powertop` as well, so this recipe follows Debian instead: Debian
## only recommends python3 and powertop, and this recipe does not make
## them runtime dependencies. Spack has no package for it.
##
## Build status: built in the cloud sandbox (V2) on 2026-12-10, with
## `repro build` and tools from PATH, from the verified archive bytes put
## in the fetch cache (GitHub's archive host was not reachable there):
## `fatrace --help` ran, and `fatrace -s 1` reported file events.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FatraceVersion* = "0.20.0"
  FatraceSourceRepository* = "https://github.com/martinpitt/fatrace"
  FatraceSourceUrl* =
    FatraceSourceRepository & "/archive/refs/tags/" & FatraceVersion &
      ".tar.gz"
  FatraceSourceHash* =
    "242d17dbb7695b1011d97bd856f0756043e6ad73470d38aa0ae69a1df7a490eb"
  FatraceMakeVars* = [
    "PREFIX=/usr",
  ]
  FatraceNativeBuildDeps* = [
    "make",
    "gcc >=11",
  ]
  FatraceExecutables* = ["fatrace", "power-usage-report"]

package fatraceSource:
  versions:
    "0.20.0":
      sourceRevision = FatraceVersion
      sourceUrl = FatraceSourceUrl
      sourceRepository = FatraceSourceRepository

  fetch:
    url: FatraceSourceUrl
    sha256: FatraceSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"

  config:
    discard

  executable fatrace:
    ## Reports system-wide file access events through fanotify.
    discard

  executable `power-usage-report`:
    ## Python 3 helper that runs `fatrace` beside `powertop`.
    discard

  build:
    setCurrentOwningPackageOverride("fatraceSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @FatraceMakeVars,
        skipConfigure = true)
      discard pkg.executable("fatrace")
      discard pkg.executable("power-usage-report")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

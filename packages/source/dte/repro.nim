## dte built from its upstream release tarball.
##
## dte is a small, configurable terminal text editor with multiple buffers
## and tabs, syntax highlighting and a command language; it draws the
## terminal itself and links nothing beyond libc.
##
## ## Source and digest
##
## Release 1.11.1, upstream's own release tarball (upstream's packaging
## notes ask packagers to use it rather than GitLab's generated archives).
## Its SHA-256 is the one upstream publishes in
## https://craigbarnes.gitlab.io/dist/dte/dte-sha256sums.txt; the file
## downloaded on 2026-12-10 hashes to it, and its detached signature
## (`.sig`) verifies against upstream's key
## A3FB922E15870DA250D9DCE1FBCC7A6B0330BEB4.
##
## ## Build
##
## No configure step. Upstream's `GNUmakefile` (GNU make 4.0 or later)
## compiles a handful of compile-only feature probes into `build/feature/`,
## generates the built-in configuration with awk, and builds with its own
## `-std=gnu11` and warning flags. Install takes `prefix` and `DESTDIR` and
## puts `usr/bin/dte`, its three prebuilt man pages, the bash completion,
## the desktop file and the AppStream metadata under `usr/share`, the same
## layout Alpine and the upstream-maintained AUR package install. `V=1`
## prints the full compiler command lines in the build log.
##
## Prior art: Nixpkgs (`pkgs/by-name/dt/dte`) builds the same release from
## the GitLab tag with no build inputs and tests `dte -V`; Spack has no
## package. Neither exposes build options, so this recipe has none.
##
## Built in the cloud sandbox (V2) on 2026-12-10: `repro build
## --tool-provisioning=path`, GCC 15.2; `dte -V` answers `dte 1.11.1`, and a
## scripted open-edit-save under `script(1)` wrote the edited file.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DteVersion* = "1.11.1"
  DteSourceUrl* =
    "https://craigbarnes.gitlab.io/dist/dte/dte-" & DteVersion & ".tar.gz"
  DteSourceHash* =
    "3d7d0d375fd31906ed436de20161dddc42d97f969a93d22b02aecfc3451e6c39"
  DteSourceRepository* = "https://gitlab.com/craigbarnes/dte"
  DteMakeVars* = [
    "prefix=/usr",
    "V=1",
  ]
  DteNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "sed",
    "uname",
  ]

package dteSource:
  versions:
    "1.11.1":
      sourceRevision = "v" & DteVersion
      sourceUrl = DteSourceUrl
      sourceRepository = DteSourceRepository

  fetch:
    url: DteSourceUrl
    sha256: DteSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## GNU make 4.0 or later: the makefiles use its target-specific
    ## variables and `else ifeq`.
    "make"
    "gcc >=11"
    ## `mk/config2c.awk` turns `config/` into the built-in configuration.
    "awk"
    ## `mk/dtfilter.sh` fills in the desktop file.
    "sed"
    ## `mk/compat.mk` reads the kernel name.
    "uname"

  config:
    discard

  executable dte:
    ## `usr/bin/dte`.
    discard

  build:
    setCurrentOwningPackageOverride("dteSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @DteMakeVars,
        skipConfigure = true,
        # Upstream's build file; the `makefile` beside it only re-runs
        # GNU make on it for BSD make users.
        configureOutputFiles = @["GNUmakefile"])
      discard pkg.executable("dte")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

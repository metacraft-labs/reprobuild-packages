## bc-gh, Gavin D. Howard's implementation of POSIX bc and dc, built from
## the upstream release source distribution and installed as `bc-gh` and
## `dc-gh`, so it can sit beside GNU bc (the catalog's `bc`).
##
## Release: bc 7.1.0 (tagged 2025-07-25), the latest release. Its notes call
## it an "UNTESTED" release and point to upstream's maintenance terms for
## testing. The last release its notes call a production release, 7.0.3,
## does not build with GCC 15; 7.1.0 is the first that does.
## Digest: computed over the bytes downloaded from `BcGhSourceUrl` on
## 2026-12-10. They verify against upstream's detached signature
## (`bc-7.1.0.tar.xz.sig`, key FF36 0647 C7A7 147F 27DA AEC1 B132 F881 C306
## 590A) and match the SHA-256 in the Arch User Repository's bc-gh
## PKGBUILD. The GitHub release page that lists upstream's own checksums
## could not be read from the build sandbox.
## Build: built in the cloud sandbox (V2): a path-mode `repro build` on
## Linux x86_64 with GCC 15.2 and glibc 2.42. `bc-gh --version` reports
## 7.1.0, and both `bc-gh` and `dc-gh` (a link to it) compute 2^200. The
## executable links only the C library.
##
## Prior art: Nixpkgs `pkgs/by-name/ga/gavin-bc/package.nix` (7.1.0, as
## `gavin-bc`) runs `configure.sh` with its defaults on the GitHub tag
## archive and links `dc` to `bc` again with a normal umask (a Darwin fix).
## Spack has no package for this bc (its `bc` is GNU bc). The recipe follows
## Nixpkgs, and differs in these ways:
##
## - It sets `EXECSUFFIX=-gh`, which installs `bc-gh`, `dc-gh` and their
##   manual pages instead of `bc` and `dc`.
## - It passes `--opt=3`. `configure.sh` adds no optimization level by
##   default, and upstream's build manual asks packagers to pass the highest
##   one.
## - It passes `--disable-nls`. With NLS on, `configure.sh` builds message
##   catalogs only when `gencat` works on the build machine and installs
##   them under `/usr/share/locale` whatever the prefix; turning NLS off
##   keeps the result the same everywhere. Messages are in English.
## - It sets `CC=gcc`, because `configure.sh` defaults to a `c99` command.
## - It fetches the release tarball rather than the tag archive. The tarball
##   ships the manual pages prebuilt, so no pandoc is needed.
##
## Nixpkgs exposes no option for this bc, so the recipe declares none.
##
## The build runs in the source tree: `configure.sh` supports a separate
## build directory, but `make` still writes its generated sources and the
## `strgen` helper into the source tree's `gen/` directory.
##
## `dc-gh` is a link to `bc-gh`; the binary acts as dc when its name starts
## with `d`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BcGhVersion* = "7.1.0"
  BcGhSourceUrl* =
    "https://github.com/gavinhoward/bc/releases/download/7.1.0/bc-7.1.0.tar.xz"
  BcGhSourceSha256* =
    "1f13663ba0f2435b684321714a4d0b9fff32bb951fc78dc7424cd69bba5c0d3a"
  BcGhSourceRepository* = "https://github.com/gavinhoward/bc"
  BcGhConfigureOptions* = ["--opt=3", "--disable-nls"]
  BcGhEnv* = [("EXECSUFFIX", "-gh"), ("CC", "gcc")]

package bcGhSource:
  versions:
    "7.1.0":
      sourceRevision = BcGhVersion
      sourceUrl = BcGhSourceUrl
      sourceRepository = BcGhSourceRepository

  fetch:
    url: BcGhSourceUrl
    sha256: BcGhSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # C compiler and the build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "xz"
    # `configure.sh` and upstream's install scripts.
    "sed"
    "find"
    "sort"
    "head"
    "ln"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  config:
    discard

  executable `bc-gh`:
    discard

  executable `dc-gh`:
    discard

  build:
    setCurrentOwningPackageOverride("bcGhSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureScriptName = "configure.sh",
        configureOptions = @BcGhConfigureOptions,
        extraEnv = @BcGhEnv)
      discard pkg.executable("bc-gh")
      discard pkg.executable("dc-gh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Links only the C library: line editing is upstream's own, so there is
    # no readline or editline.
    discard

## lnav, the log file navigator, built from the upstream release tarball.
##
## lnav merges log files into one view ordered by time, recognises common
## log formats, highlights errors and warnings, follows files as they grow,
## and runs SQL queries over log messages through SQLite virtual tables.
##
## Version 0.14.1 (tag `v0.14.1`, 2026-08-24), the latest stable release
## (0.15.0 is still in beta). The tarball is the release asset upstream
## publishes. It ships the generated `configure` and the re2c output, so
## neither the autotools nor re2c run during the build. Upstream publishes
## no checksum, so the SHA-256 below was computed over the asset downloaded
## in this session. The SHA-512 of the same download matches the one
## Fedora records for this tarball in its `sources` file.
##
## Build status: not built.
##
## Prior art: nixpkgs `pkgs/by-name/ln/lnav/package.nix` (0.14.1). Spack
## has no lnav package. Differences from nixpkgs:
##
## * libarchive is off (`--without-libarchive`), so lnav does not open
##   files inside archives. nixpkgs links libarchive.
## * The Rust extension is off (`--without-cargo`). nixpkgs builds it when
##   `prqlSupport` is true, its default for native builds, from vendored
##   crates. Without it lnav has no PRQL queries and no
##   `:external-access`. That option is not mirrored here: building the
##   extension needs cargo and a pinned set of vendored crates.
## * nixpkgs also lists readline and gpm, which lnav 0.14.1's configure no
##   longer checks for. lnav draws its interface through a bundled copy of
##   notcurses with its own terminfo reader, so neither readline nor
##   ncurses is a dependency.
## * nixpkgs regenerates `configure` with `autogen.sh` from a git checkout.
##   This recipe uses the release tarball's `configure`.
##
## libunistring is a hard requirement: configure stops without
## `uc_width` and `uniwidth.h`. bzip2 is optional upstream and enabled here.
## SQLite 3.9 is configure's own minimum. libcurl must be 7.62 or later,
## although configure accepts 7.23: lnav calls `curl_url()`, which 7.62
## added.
##
## The library checks below are pointed at the catalog builds:
## `--with-pcre2`, `--with-sqlite3` and `--with-libcurl` take the dependency
## prefix, and `--disable-system-paths` stops configure from adding
## `/usr/local` and `/usr` search paths of its own. lnav's libcurl check uses
## `curl-config` when it finds one under the given prefix and otherwise
## needs the link flags in `LIBCURL`, which the build sets to `-lcurl`.
##
## The tarball carries a prebuilt Cosmopolitan binary,
## `src/tailer/tailer.ape`, which lnav embeds and copies to remote hosts to
## follow their logs over ssh. It is not rebuilt from source here.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  LnavVersion* = "0.14.1"
  LnavSourceRepository* = "https://github.com/tstack/lnav"
  LnavSourceUrl* =
    LnavSourceRepository & "/releases/download/v" & LnavVersion &
      "/lnav-" & LnavVersion & ".tar.bz2"
  LnavSourceHash* =
    "7072b45e74b9d5e2d1316f49e13d200e05ccde52631a4d4b5469bbaba5e159b2"
  LnavNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "cmp",
    "diff",
  ]
  LnavBuildDeps* = [
    "sqlite >=3.9",
    "pcre2",
    "curl >=7.62",
    "zlib",
    "bzip2",
    "libunistring",
  ]
  LnavFixedConfigureOptions* = [
    "--disable-system-paths",
    "--without-libarchive",
    "--without-cargo",
  ]
  LnavExtraEnv* = [
    ("LIBCURL", "-lcurl"),
  ]

proc lnavConfigureOptions*(): seq[string] =
  result = @LnavFixedConfigureOptions
  result.add("--with-pcre2=" & sourcePackageInstallRoot("pcre2") & "/usr")
  result.add("--with-sqlite3=" & sourcePackageInstallRoot("sqlite") & "/usr")
  result.add("--with-libcurl=" & sourcePackageInstallRoot("curl") & "/usr")

package lnavSource:
  versions:
    "0.14.1":
      sourceRevision = "v0.14.1"
      sourceUrl = LnavSourceUrl
      sourceRepository = LnavSourceRepository

  fetch:
    url: LnavSourceUrl
    sha256: LnavSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The generated configure and config.status run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"

  buildDeps:
    "sqlite >=3.9"
    "pcre2"
    "curl >=7.62"
    "zlib"
    "bzip2"
    "libunistring"

  config:
    discard

  executable lnav:
    discard

  build:
    setCurrentOwningPackageOverride("lnavSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = lnavConfigureOptions(),
        extraEnv = @LnavExtraEnv)
      discard pkg.executable("lnav")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sqlite >=3.9"
    "pcre2"
    "curl >=7.62"
    "zlib"
    "bzip2"
    "libunistring"

## fswatch built from its upstream release tarball.
##
## fswatch is a cross-platform file change monitor: it prints the paths that
## change under the directories it watches, through the best monitor the
## platform has (inotify and fanotify on Linux, FSEvents on macOS, kqueue on
## the BSDs, a portable stat-based poll everywhere). Many tools and scripts
## run it for that portability. `libfswatch` is the C++ library (with a C
## API) behind it.
##
## The fetch pins the distribution tarball upstream attaches to the GitHub
## release, which carries the generated `configure`, the translations'
## `.gmo` files, the Info manual and the man page, so no autotools,
## gettext or texinfo run here. Upstream publishes no checksum for it: the
## SHA-256 is that of the bytes downloaded from the release (2026-12-10),
## and it is the SHA-256 Homebrew's formula pins for the same URL.
##
## Nixpkgs (`pkgs/by-name/fs/fswatch`) builds the tag archive instead, so it
## regenerates the build system (autoreconfHook, gettext, libtool,
## texinfo); its stdenv adds `--disable-static`, which this recipe passes
## too. Native Language Support is on in Nixpkgs, and here by default: the
## `nls` configurable turns it off (`--disable-nls`). The messages come from
## the C library's gettext. Spack has no package for it.
##
## The `fswatch` program links against `libfswatch`. Nixpkgs' linker
## wrapper puts the output's `lib` on the program's run path by itself;
## here `LDFLAGS` puts the `usr/lib` of this package's install tree there,
## as the gettext recipe does for its tools, so the staged `fswatch` loads
## the library built with it. The install mirror rewrites the run path of
## its own copy to `$ORIGIN`-relative entries.
##
## Build status: built in the cloud sandbox (V2) on 2026-12-11, with
## `repro build` and tools from PATH: the staged `fswatch` found
## `libfswatch` through its run path, and `fswatch -1` reported a file
## created in the watched directory.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  FswatchVersion* = "1.22.0"
  FswatchSourceRepository* = "https://github.com/emcrisostomo/fswatch"
  FswatchSourceUrl* =
    FswatchSourceRepository & "/releases/download/" & FswatchVersion &
      "/fswatch-" & FswatchVersion & ".tar.gz"
  FswatchSourceHash* =
    "fa6e2becba0a629964b466b39c5997e72d8a6da40d82b88190aae7359065c758"
  FswatchNlsConfigKey* = "package.fswatchSource.nls"
    ## The key of the `nls` configurable the `config:` block declares.
  FswatchNativeBuildDeps* = [
    "awk",
    "diff",
    "cmp",
    "make",
    "gcc >=11",
  ]

func fswatchConfigureOptions*(nls: bool): seq[string] =
  ## The configure options for a build with or without Native Language
  ## Support. Rendered by one function so the build and the tests agree.
  result = @["--disable-static"]
  result.add(if nls: "--enable-nls" else: "--disable-nls")

proc fswatchNlsRequested*(): bool =
  ## The `nls` configurable, `true` unless overridden. Read through the
  ## key-only reader, so a misspelt key fails instead of answering with a
  ## default.
  readConfigurable[bool](FswatchNlsConfigKey)

proc fswatchBuildEnvironment*(): seq[(string, string)] =
  ## The environment of the configure, make and install actions: a run
  ## path to the install tree's `usr/lib`, where `libfswatch` lands.
  @[(
    "LDFLAGS",
    "-Wl,-rpath," & sourcePackageInstallPath("fswatch", "usr", "lib")
  )]

package fswatchSource:
  versions:
    "1.22.0":
      sourceRevision = FswatchVersion
      sourceUrl = FswatchSourceUrl
      sourceRepository = FswatchSourceRepository

  fetch:
    url: FswatchSourceUrl
    sha256: FswatchSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `configure` and `config.status` run awk, diff and cmp.
    "awk"
    "diff"
    "cmp"
    "make"
    ## C++17: configure requires it, and libfswatch is C++.
    "gcc >=11"

  config:
    ## Native Language Support: installs the translations and has fswatch
    ## look its messages up through the C library's gettext. On by default,
    ## as in Nixpkgs.
    nls: bool = true

  executable fswatch:
    ## Prints the paths that change under the watched directories.
    discard

  library libfswatch:
    ## `libfswatch.so`, the monitor library with its C++ and C headers
    ## under `include/libfswatch`.
    discard

  build:
    setCurrentOwningPackageOverride("fswatchSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = fswatchConfigureOptions(fswatchNlsRequested()),
        extraEnv = fswatchBuildEnvironment())
      discard pkg.executable("fswatch")
      discard pkg.library("libfswatch")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

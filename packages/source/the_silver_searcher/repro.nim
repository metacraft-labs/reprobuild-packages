## The Silver Searcher (`ag`), the code-searching tool, built from the
## upstream release tarball.
##
## ag searches a directory tree for a regular expression, like ack but
## faster. It skips files matched by `.gitignore`, `.hgignore` and `.ignore`
## and searches inside gzip- and xz-compressed files. The install provides
## `ag`, its man page and bash and zsh completions.
##
## Version 2.2.0 (2018-08-06) is upstream's latest release. Upstream signs
## its release tarballs with GPG but publishes no checksum, so the SHA-256
## below was computed over the tarball downloaded in this session. Its
## detached signature (`the_silver_searcher-2.2.0.tar.gz.asc`) verifies
## against the author's key,
## D96E31F040F91A0F864D3D71556BBFF03F0A04B6, and Spack's
## `the_silver_searcher` package records the same SHA-256 for 2.2.0. The
## tarball ships the generated `configure`.
##
## Build status: not built.
##
## Prior art: Spack `the_silver_searcher` (2.2.0) and the nixpkgs
## `silver-searcher` expression (2.2.0), last in the nixos-25.11 branch.
## nixpkgs has since removed it, noting that it has seen no development
## since 2020 and is stuck on the obsolete PCRE1, and suggests
## `silver-searcher-ng`, a fork ported to PCRE2.
##
## Like Spack and nixpkgs, this builds against PCRE1 (the catalog's
## `pcre`), xz and zlib, and compiles with `-fcommon`: ag's headers define
## global variables without `extern`, so the link fails under GCC 10 and
## later, which default to `-fno-common`. Like nixpkgs on Linux, it links
## `-lgcc_s`: search threads end with `pthread_exit`, for which glibc loads
## `libgcc_s.so.1`, and linking it makes it one of the executable's own
## dependencies. nixpkgs' completion patch is applied as a make variable:
## the bash completion goes to `share/bash-completion/completions` instead
## of `share/the_silver_searcher/completions`. Neither Spack nor nixpkgs
## offers a variant or option for ag.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TheSilverSearcherVersion* = "2.2.0"
  TheSilverSearcherSourceUrl* =
    "https://geoff.greer.fm/ag/releases/the_silver_searcher-" &
      TheSilverSearcherVersion & ".tar.gz"
  TheSilverSearcherSourceHash* =
    "d9621a878542f3733b5c6e71c849b9d1a830ed77cb1a1f6c2ea441d4b0643170"
  TheSilverSearcherSourceRepository* =
    "https://github.com/ggreer/the_silver_searcher"
  TheSilverSearcherNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "awk",
    "cmp",
    "diff",
  ]
  TheSilverSearcherBuildDeps* = [
    "pcre",
    "xz",
    "zlib",
  ]
  TheSilverSearcherConfigureOptions* = [
    "LIBS=-lgcc_s",
  ]
  TheSilverSearcherExtraEnv* = [
    ("CFLAGS", "-O2 -fcommon"),
  ]
  TheSilverSearcherMakeVars* = [
    "bashcompdir=/usr/share/bash-completion/completions",
  ]

package theSilverSearcherSource:
  versions:
    "2.2.0":
      sourceRevision = "2.2.0"
      sourceUrl = TheSilverSearcherSourceUrl
      sourceRepository = TheSilverSearcherSourceRepository

  fetch:
    url: TheSilverSearcherSourceUrl
    sha256: TheSilverSearcherSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure finds PCRE and liblzma through their pkg-config files.
    "pkg-config"
    ## The generated configure and config.status run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"

  buildDeps:
    "pcre"
    "xz"
    "zlib"

  config:
    discard

  executable ag:
    discard

  build:
    setCurrentOwningPackageOverride("theSilverSearcherSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = @TheSilverSearcherConfigureOptions,
        makeVars = @TheSilverSearcherMakeVars,
        extraEnv = @TheSilverSearcherExtraEnv)
      discard pkg.executable("ag")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pcre"
    "xz"
    "zlib"

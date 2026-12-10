## greed built from its upstream release.
##
## greed is Eric S. Raymond's "Game of Consumption" for the terminal: eat
## your way across a grid of numbers for as long as the moves last. Since
## 5.0 it is a Rust program that draws with crossterm instead of curses,
## so it needs no ncurses.
##
## The fetch pins the 5.2 release tarball from upstream's site. Upstream
## publishes no checksum for it, so the SHA-256 is computed over the bytes
## downloaded from that URL. The site's HTTPS certificate does not match
## its host name, so the URL is plain HTTP; the digest is what
## authenticates the bytes. Build status: not built.
##
## The crate closure is the release's `Cargo.lock`, vendored from the
## manifest beside this file with the checksums the lockfile records.
##
## Upstream's Makefile passes two values to cargo through the environment,
## and the recipe passes the same two:
##
## * `RELEASE=5.2` is the version the game prints; without it the binary
##   calls itself a "(dev-build)".
## * `SCOREFILE=/var/games/greed.hs` is the shared score table. The game
##   writes there only if it can open that file for writing, which the
##   package does not arrange; otherwise it keeps each user's scores in
##   `~/.greedscores`.
##
## The man page is not built: it needs asciidoctor, which the catalog does
## not carry.
##
## Nixpkgs (`pkgs/by-name/gr/greed`) builds the same release with
## `buildRustPackage`; it rewrites the score path in the Makefile, which
## `buildRustPackage` never runs, so its binary keeps upstream's defaults.
## Neither Nixpkgs nor Spack exposes build options for this package, so
## `config:` is empty.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GreedVersion* = "5.2"
  GreedSourceUrl* =
    "http://www.catb.org/~esr/greed/greed-" & GreedVersion & ".tar.gz"
  GreedSourceHash* =
    "4d72075bcf9d951c247bec7cc9d2a64f2319e96784c895835bc880b93430fd7b"
  GreedSourceRepository* = "https://gitlab.com/esr/greed"
  GreedScoreFile* = "/var/games/greed.hs"
  GreedBuildEnv* = [
    ("RELEASE", GreedVersion),
    ("SCOREFILE", GreedScoreFile),
  ]
  GreedNativeBuildDeps* = [
    "cargo >=1.85",
    "rustc >=1.85",
    "gcc >=11",
  ]

package greedSource:
  versions:
    "5.2":
      sourceRevision = GreedVersion
      sourceUrl = GreedSourceUrl
      sourceRepository = GreedSourceRepository

  fetch:
    url: GreedSourceUrl
    sha256: GreedSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.85"
    "rustc >=1.85"
    ## rustc links the executable through `cc` from PATH, and an action's
    ## PATH holds only what the recipe declares.
    "gcc >=11"

  config:
    discard

  executable greed:
    discard

  build:
    setCurrentOwningPackageOverride("greedSource")
    try:
      let pkg = cargo_package(extraEnv = @GreedBuildEnv)
      discard pkg.executable("greed")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

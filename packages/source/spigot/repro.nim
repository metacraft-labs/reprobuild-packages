## spigot, Simon Tatham's exact real calculator, built from the upstream
## release source distribution.
##
## Release: spigot 20261009.b2c2295 (built from commit b2c2295, dated
## 2026-10-08), the release the homepage links. Upstream names releases by
## date and commit and keeps only the newest tarball on its site, so
## `SpigotSourceUrl` stops answering once a newer release is published.
## Digest: upstream publishes no checksum or signature. The SHA-256 was
## computed over the bytes downloaded from `SpigotSourceUrl` on 2026-12-10;
## Homebrew's spigot formula records the same digest for the same URL.
## Build: not built.
##
## Prior art: Nixpkgs `pkgs/by-name/sp/spigot/package.nix` (20240909.f158e08)
## builds with CMake against gmp and ncurses, with halibut and perl for the
## manual page and HTML manual. Spack has no spigot package. The recipe
## follows Nixpkgs' CMake build and libraries. It does not declare halibut
## (not in this catalog), so the manual page and HTML manual are not built.
## Nixpkgs exposes no option for spigot, so the recipe declares none.
##
## Upstream moved from Autotools to CMake in 2021 (commit 7dd3cfd); the
## release tarball has no `configure` script.
##
## GMP: `USE_GMP` (on by default) falls back to spigot's own big-integer code
## when it cannot find GMP. The recipe turns that fallback into a configure
## error, so a build that lost GMP fails instead of running slower. ncurses
## gives the terminfo access spigot uses to print tentative digits on a
## terminal. `spigot --version` reports the big-integer provider.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SpigotVersion* = "20261009.b2c2295"
  SpigotSourceUrl* =
    "https://www.chiark.greenend.org.uk/~sgtatham/spigot/spigot-20261009.b2c2295.tar.gz"
  SpigotSourceSha256* =
    "2433c4e1f64248f6ed65aacc79f5607360412e9aca01cd52eabec8a06ec331ae"
  SpigotSourceRepository* = "https://git.tartarus.org/simon/spigot.git"
  SpigotLibraryDeps* = ["gmp >=6", "ncurses >=6"]
  SpigotCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "USE_GMP=ON",
  ]
  SpigotRequireGmpPatch* =
    "sed -i 's/message(\"-- Bigint provider: internal\")/" &
    "message(FATAL_ERROR \"spigot: GMP was not found\")/' src/CMakeLists.txt"
    ## Makes the configure step fail where upstream would fall back to its
    ## own big-integer code.

package spigotSource:
  versions:
    "20261009.b2c2295":
      sourceRevision = "b2c2295"
      sourceUrl = SpigotSourceUrl
      sourceRepository = SpigotSourceRepository

  fetch:
    url: SpigotSourceUrl
    sha256: SpigotSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # CMake build driver and backend, and the C++14 compiler.
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # The source patch and the CMake probes.
    "sed"
    "grep"
    "find"
    "head"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "ln"
    "patchelf"

  buildDeps:
    # Big-integer arithmetic, and terminfo for tentative output.
    "gmp >=6"
    "ncurses >=6"

  config:
    discard

  executable spigot:
    discard

  build:
    setCurrentOwningPackageOverride("spigotSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @SpigotCacheVars,
        srcPatches = @[SpigotRequireGmpPatch])
      discard pkg.executable("spigot")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The binary links libgmp and the terminfo library.
    "gmp >=6"
    "ncurses >=6"

## ugrep, the grep-compatible file searcher, built from the upstream
## release tag archive.
##
## ugrep searches files, compressed files and archives with grep's options
## and output format, and adds an interactive query UI (`ug -Q`), Boolean
## queries, fuzzy matching and an index (`ugrep-indexer`). The install
## provides `ugrep`, `ug` (a copy of `ugrep` that reads `.ugrep`
## configuration files), the `ugrep+` and `ug+` filter wrappers,
## `ugrep-indexer`, the man pages, the predefined patterns under
## `share/ugrep/patterns` and bash, fish and zsh completions.
##
## Version 7.8.5 (tag `v7.8.5`, 2026-09-15), the latest stable release.
## Upstream publishes no checksum for its tag archive, so the SHA-256 below
## was computed over bytes downloaded in this session. GitHub's archive URL
## answers 403 from the sandbox, so the bytes came from Alpine's distfiles
## mirror. They are identical to `git archive --prefix=ugrep-7.8.5/ v7.8.5 |
## gzip -cn` run on the upstream tag, and Arch, Homebrew and FreeBSD record
## the same SHA-256.
##
## Build status: not built.
##
## Prior art: nixpkgs `pkgs/by-name/ug/ugrep/package.nix` (7.8.5). Spack has
## no ugrep package. Like nixpkgs, this builds with PCRE2, zlib, bzip2, xz
## and zstd from the catalog. It turns off what nixpkgs adds beyond those
## (lz4, brotli, bzip3 and Boost.Regex), because the catalog has no source
## recipe for them yet. ugrep's bundled 7-Zip reader (`lzma/C`) still opens
## `.7z` archives.
##
## nixpkgs option mirrored: `createGrepReplacementLinks`, off by default,
## adds `grep`, `egrep`, `fgrep`, `zgrep`, `zegrep` and `zfgrep` links to
## `ugrep`. ugrep switches to GNU grep compatible behaviour when called by
## those names. Not mirrored: `wrapWithFilterUtils`, which puts poppler,
## antiword, pandoc and exiftool on the filter wrappers' PATH. The catalog
## has no recipe for those tools.
##
## Deterministic SIMD code: run natively, configure picks AVX2 or AVX512BW
## code by executing test programs on the build machine, so the result
## would depend on the builder's CPU. The make variables below set the
## result configure reaches when it compiles those probes without running
## them, as it does when cross compiling. ugrep compiles its AVX2 and
## AVX512BW matchers into separate objects and picks one at run time by
## checking the CPU, so the binary runs on any x86-64 machine.
##
## The build runs in the source tree: configure.ac adds `-I../lzma/C`,
## which is relative to each build subdirectory.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  UgrepVersion* = "7.8.5"
  UgrepSourceRepository* = "https://github.com/Genivia/ugrep"
  UgrepSourceUrl* =
    UgrepSourceRepository & "/archive/refs/tags/v" & UgrepVersion & ".tar.gz"
  UgrepSourceHash* =
    "f080ab6cd9d96a5357570cb60a99e09ebe5eef11cf322c35373dbe815378a1f2"
  UgrepNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "cmp",
    "diff",
    "ln",
  ]
  UgrepBuildDeps* = [
    "pcre2",
    "zlib",
    "bzip2",
    "xz",
    "zstd",
  ]
  UgrepFixedConfigureOptions* = [
    "--without-lz4",
    "--without-brotli",
    "--without-bzip3",
    "--without-boost-regex",
    "--with-bash-completion-dir=/usr/share/bash-completion/completions",
    "--with-fish-completion-dir=/usr/share/fish/vendor_completions.d",
    "--with-zsh-completion-dir=/usr/share/zsh/site-functions",
  ]
  UgrepSimdMakeVars* = [
    "SIMD_FLAGS=-msse2 -DHAVE_AVX512BW",
    "SIMD_AVX2_FLAGS=-mavx2",
    "SIMD_AVX512BW_FLAGS=-mavx512bw",
  ]
  UgrepGrepNames* = ["grep", "egrep", "fgrep", "zgrep", "zegrep", "zfgrep"]
  UgrepGrepLinksConfigKey* =
    "package.ugrepSource.createGrepReplacementLinks"

proc ugrepConfigureOptions*(): seq[string] =
  ## ugrep's library checks try `/usr/local` and `/usr` unless given a
  ## directory. Point each one at the catalog build of the library so a
  ## copy installed on the build machine is never used.
  result = @[
    "--with-pcre2=" & sourcePackageInstallRoot("pcre2") & "/usr",
    "--with-zlib=" & sourcePackageInstallRoot("zlib") & "/usr",
    "--with-bzlib=" & sourcePackageInstallRoot("bzip2") & "/usr",
    "--with-lzma=" & sourcePackageInstallRoot("xz") & "/usr",
    "--with-zstd=" & sourcePackageInstallRoot("zstd") & "/usr",
  ]
  result.add(@UgrepFixedConfigureOptions)

proc ugrepGrepLinksRequested*(): bool =
  ## The `createGrepReplacementLinks` configurable, `false` unless
  ## overridden.
  readConfigurable[bool](UgrepGrepLinksConfigKey)

proc ugrepPostInstallCommands*(grepLinks: bool): seq[string] =
  if grepLinks:
    for name in UgrepGrepNames:
      result.add("ln -sf ugrep \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/" &
        name & "\"")

package ugrepSource:
  versions:
    "7.8.5":
      sourceRevision = "v7.8.5"
      sourceUrl = UgrepSourceUrl
      sourceRepository = UgrepSourceRepository

  fetch:
    url: UgrepSourceUrl
    sha256: UgrepSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The generated configure and config.status run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    ## `make install` links `ug.1` to `ugrep.1` and the completions.
    "ln"

  buildDeps:
    "pcre2"
    "zlib"
    "bzip2"
    "xz"
    "zstd"

  config:
    ## Mirrors nixpkgs' `createGrepReplacementLinks`: also install `grep`,
    ## `egrep`, `fgrep`, `zgrep`, `zegrep` and `zfgrep` as links to
    ## `ugrep`. Off by default, so the package does not shadow GNU grep.
    createGrepReplacementLinks: bool = false

  executable ugrep:
    discard

  executable ug:
    discard

  executable `ugrep-indexer`:
    discard

  build:
    setCurrentOwningPackageOverride("ugrepSource")
    try:
      let pkg = autotools_package(srcDir = "./src", buildDir = "src",
        configureOptions = ugrepConfigureOptions(),
        makeVars = @UgrepSimdMakeVars,
        postInstallCommands =
          ugrepPostInstallCommands(ugrepGrepLinksRequested()))
      discard pkg.executable("ugrep")
      discard pkg.executable("ug")
      discard pkg.executable("ugrep-indexer")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pcre2"
    "zlib"
    "bzip2"
    "xz"
    "zstd"

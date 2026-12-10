## dav1d, VideoLAN's AV1 decoder, built from the upstream release tarball.
##
## dav1d is the free AV1 decoder that ffmpeg, mpv, libavif, libheif and
## browsers use. Meson project; on x86 its hand-written assembly is built
## with nasm (>= 2.14), which is what makes decoding fast enough for video.
##
## Source: the release tarball from downloads.videolan.org. Its SHA-256 is
## the one upstream publishes beside it (`dav1d-1.5.5.tar.xz.sha256`); the
## downloaded bytes were checked against it.
##
## Build status: built in the cloud sandbox (V2).
##
## Options mirror Nixpkgs' `dav1d` (`withTools`, `withExamples`,
## `useVulkan`): `withTools` is on here, unlike Nixpkgs, so the package
## ships the `dav1d` CLI that a build is smoke-tested with. The examples
## (`dav1dplay`) need SDL2 and libplacebo, which the catalog does not carry,
## so they stay off and are not offered. `enableAsm` mirrors meson's
## `enable_asm`; turning it off builds the C code paths only, at a large
## decode speed cost. nasm stays a declared build dependency either way,
## also on hosts that never assemble x86: dependency blocks are resolved
## when the recipe compiles, before any option is read, so the solver still
## provisions it. Upstream tests are off: they fetch the `checkasm` subproject
## from git. `xxhash_muxer` is disabled so a stray host `xxhash.h` cannot
## change what the CLI is built with.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Dav1dVersion* = "1.5.5"
  Dav1dSourceUrl* =
    "https://downloads.videolan.org/pub/videolan/dav1d/" & Dav1dVersion &
      "/dav1d-" & Dav1dVersion & ".tar.xz"
  Dav1dSourceHash* =
    "ca96b1d0ba3f01f55de7231d775892b64994ba061aaeeaaa4f662a390b3abf9e"
  Dav1dSourceRepository* = "https://code.videolan.org/videolan/dav1d"
  Dav1dFixedOptions* = [
    "default_library=shared",
    "enable_tests=false",
    "enable_examples=false",
    "enable_docs=false",
    "xxhash_muxer=disabled",
  ]
  Dav1dNativeBuildDeps* = [
    "meson >=0.54",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "nasm >=2.14",
  ]

proc dav1dConfigureOptions*(withTools, enableAsm: bool): seq[string] =
  ## The meson `-D` options for the given recipe options.
  result = @Dav1dFixedOptions
  result.add("enable_tools=" & $withTools)
  result.add("enable_asm=" & $enableAsm)

package dav1dSource:
  versions:
    "1.5.5":
      sourceRevision = Dav1dVersion
      sourceUrl = Dav1dSourceUrl
      sourceRepository = Dav1dSourceRepository

  fetch:
    url: Dav1dSourceUrl
    sha256: Dav1dSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.54"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    ## The x86 assembly; meson refuses nasm older than 2.14. Declared
    ## whatever `enableAsm` says (see the module header).
    "nasm >=2.14"

  config:
    ## Build the `dav1d` command-line decoder (Nixpkgs `withTools`).
    withTools: bool = true
    ## Build the SIMD assembly (meson `enable_asm`).
    enableAsm: bool = true

  library libdav1d:
    ## `libdav1d.so.7` and `dav1d.pc`.
    discard

  executable dav1d:
    ## The command-line decoder; `dav1d --version` prints to stderr.
    discard

  build:
    let withTools = readConfigurable[bool]("package.dav1dSource.withTools")
    let enableAsm = readConfigurable[bool]("package.dav1dSource.enableAsm")
    setCurrentOwningPackageOverride("dav1dSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = dav1dConfigureOptions(withTools, enableAsm),
        wrapMode = "nodownload")
      discard pkg.library("libdav1d")
      if withTools:
        discard pkg.executable("dav1d")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

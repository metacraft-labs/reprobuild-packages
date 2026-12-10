## WavPack built from its upstream release tarball.
##
## WavPack is a lossless (and hybrid lossy) audio codec: `libwavpack` and
## the `wavpack`, `wvunpack`, `wvgain` and `wvtag` commands. Music players
## and taggers link `libwavpack` to read `.wv` files.
##
## Digest: upstream publishes no checksum. The SHA-256 below was computed
## over the bytes downloaded from https://www.wavpack.com/ (identical to the
## GitHub release asset); their SHA-512 matches the one Arch Linux records
## for the same tarball.
##
## Build status: built in the cloud sandbox (V2) -- see the commit that
## records the run; until then, read this as not built.
##
## Prior art: Nixpkgs `pkgs/by-name/wa/wavpack/package.nix` (5.9.0,
## autotools from the git snapshot through autoreconf, `libiconv` input, no
## patches, no flags, no override arguments). Spack has no wavpack package.
## The release tarball ships its generated `configure`, so no autoreconf is
## needed. iconv (for the programs' tag conversion) comes from glibc.
## 5.9.0 has no libcrypto option any more (MD5 is built in). Upstream's own
## configure switches are offered as configurables with upstream's
## defaults: `legacy` (pre-4.0 decoding, off), `dsd` (on), `assembly`
## (`--enable-asm`, on; Arch turns it off, Nixpkgs keeps it) and `threads`
## (on).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  WavpackVersion* = "5.9.0"
  WavpackSourceUrl* =
    "https://www.wavpack.com/wavpack-" & WavpackVersion & ".tar.xz"
  WavpackSourceSha256* =
    "b5291bc4e6d69ebbd3da3800c5bf4a70f19bb92679b23e09b3b612c1e648d1ff"
  WavpackSourceRepository* = "https://github.com/dbry/WavPack"

  WavpackLegacyConfigKey* = "package.wavpackSource.legacy"
  WavpackDsdConfigKey* = "package.wavpackSource.dsd"
  WavpackAssemblyConfigKey* = "package.wavpackSource.assembly"
  WavpackThreadsConfigKey* = "package.wavpackSource.threads"

func enableFlag(feature: string; on: bool): string =
  (if on: "--enable-" else: "--disable-") & feature

func wavpackConfigureOptions*(legacy: bool = false;
                              dsd, assembly, threads: bool = true):
                              seq[string] =
  @[
    enableFlag("legacy", legacy),
    enableFlag("dsd", dsd),
    enableFlag("asm", assembly),
    enableFlag("threads", threads),
    # The tarball ships its generated build system; never rerun autotools.
    "--disable-maintainer-mode",
    "--disable-dependency-tracking",
    "--disable-static",
    "--disable-rpath",
  ]

proc wavpackLegacyRequested*(): bool =
  readConfigurable[bool](WavpackLegacyConfigKey)

proc wavpackDsdRequested*(): bool =
  readConfigurable[bool](WavpackDsdConfigKey)

proc wavpackAssemblyRequested*(): bool =
  readConfigurable[bool](WavpackAssemblyConfigKey)

proc wavpackThreadsRequested*(): bool =
  readConfigurable[bool](WavpackThreadsConfigKey)

package wavpackSource:
  versions:
    "5.9.0":
      sourceRevision = WavpackVersion
      sourceUrl = WavpackSourceUrl
      sourceRepository = WavpackSourceRepository

  fetch:
    url: WavpackSourceUrl
    sha256: WavpackSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler (it also assembles the x86-64 `.S` routines) and the
    # release-tarball build driver.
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
    # Configure probes and generated-file transforms.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  config:
    ## Decode files written by WavPack before 4.0. Upstream default: off.
    legacy: bool = false
    ## DSD (1-bit audio) support. Upstream default: on.
    dsd: bool = true
    ## The hand-written x86-64 assembly routines (`--enable-asm`; `asm` is
    ## a Nim keyword). Upstream default: on.
    assembly: bool = true
    ## Multithreaded encoding and decoding. Upstream default: on.
    threads: bool = true

  library libwavpack:
    ## `libwavpack.so.1`, `include/wavpack/wavpack.h` and `wavpack.pc`.
    discard

  executable wavpack:
    discard

  executable wvunpack:
    discard

  executable wvgain:
    discard

  executable wvtag:
    discard

  build:
    setCurrentOwningPackageOverride("wavpackSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = wavpackConfigureOptions(
          wavpackLegacyRequested(), wavpackDsdRequested(),
          wavpackAssemblyRequested(), wavpackThreadsRequested()))
      discard pkg.library("libwavpack")
      for program in ["wavpack", "wvunpack", "wvgain", "wvtag"]:
        discard pkg.executable(program)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

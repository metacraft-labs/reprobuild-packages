import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/adapters/cross_zig
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/operations/zig_c
import repro_dsl_stdlib/types/package_result

proc zstdTargetMakeVars*(ct: CrossTarget): seq[string] =
  ## The make variables a cross build for `ct` adds; `ct` is nil for a
  ## native build.
  ##
  ## `lib/libzstd.mk` adds `decompress/huf_decompress_amd64.S` to the library
  ## for every CPU and leaves it to the preprocessor to empty the file
  ## anywhere but x86-64. On 32-bit ARM the empty object still carries build
  ## attributes. Zig 0.14 (LLVM 19) writes `Tag_FP_arch: VFPv3` there and, as
  ## for any assembly file, no `Tag_ABI_VFP_args`, so the build's object check
  ## refuses `libzstd.a` on a hard-float triple: it reads a base-PCS object
  ## compiled for an FPU. Zig 0.13 wrote no `Tag_FP_arch`.
  ##
  ## `ZSTD_NO_ASM=1` is upstream's switch for leaving the file out. It also
  ## defines `ZSTD_DISABLE_ASM`, which changes x86-64 code only. The switch
  ## goes to every target but x86-64, which keeps the assembly decoder; only
  ## the 32-bit ARM targets were refused. Make ignores a variable it does not
  ## know, so a version bump must check that `libzstd.mk` still reads it.
  if ct != nil and not ct.triple.startsWith("x86_64-"):
    result.add("ZSTD_NO_ASM=1")

package zstdSource:
  versions:
    "1.5.7":
      sourceRevision = "v1.5.7"
      sourceUrl = "https://github.com/facebook/zstd/archive/v1.5.7.tar.gz"
      sourceRepository = "https://github.com/facebook/zstd"
  fetch:
    url: "https://github.com/facebook/zstd/archive/v1.5.7.tar.gz"
    sha256: "37d7284556b20954e56e1ca85b80226768902e2edabd3b649e9e72c0c9012ee3"
    extractStrip: 1
  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## zig is the C toolchain of a cross build: `autotools_package` threads a
    ## zig `--target` with CC/AR/RANLIB naming its wrappers. Declared
    ## unconditionally, because dependency blocks are resolved at compile
    ## time; a native build never runs it. The Nim fork links this library
    ## when it is built for a target (the `nim-fork` recipe).
    "zig >=0.13 <0.14"
  buildDeps:
    "zlib"
  config:
    discard
  library libzstd:
    discard
  build:
    setCurrentOwningPackageOverride("zstdSource")
    try:
      let pkg = autotools_package(srcDir = "./src", configureOptions = @[
        "PREFIX=/usr",
        # Keep optional formats independent of libraries in the caller's shell.
        "HAVE_ZLIB=1",
        "HAVE_LZMA=0",
        "HAVE_LZ4=0",
      ] & zstdTargetMakeVars(activeZigCrossTarget()), skipConfigure = true)
      discard pkg.library("libzstd")
    finally:
      clearCurrentOwningPackageOverride()
  runtimeDeps:
    "zlib"

## Source-from-tarball NASM recipe.
##
## NASM, the Netwide Assembler, assembles the x86 SIMD kernels of the codec
## libraries (libjpeg-turbo, x264, dav1d, ffmpeg); without it they fall back
## to plain C. This recipe realizes the ``nasm`` interface owned by
## reprobuild's standard library (which also offers it through Nix); it does
## not redefine that interface. Upstream publishes no Linux x86_64 binary
## archive, so there is no archive realization to add.
##
## ## Source and digest
##
## NASM 3.02, the latest stable release on www.nasm.us (later directories
## are release candidates). Upstream publishes neither checksums nor
## signatures for it, so the SHA-256 below was computed over bytes
## downloaded from www.nasm.us. It equals the digest Nixpkgs
## (``pkgs/by-name/na/nasm``) pins for the same ``.tar.xz``; Spack pins the
## ``.tar.bz2``.
##
## Build status: not built.
##
## ## Build shape and options
##
## Plain autotools: the release tarball ships ``configure`` and the
## perl-generated tables, and perl is declared as Nixpkgs does for the
## build's regeneration rules.
##
##   * The source patch backports upstream commit 8890d723d0aa ("outobj: fix
##     buffer overflow when too many segments in a group", upstream issue
##     203), as Nixpkgs does for 3.02. It is applied as an anchored edit that
##     fails the build if the anchor is missing and is skipped once applied.
##   * ``--without-zlib`` builds NASM's bundled zlib, as Nixpkgs ends up
##     doing; Spack links an external zlib. Without the flag configure would
##     link whatever zlib the build host happens to have.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NasmVersion* = "3.02"
  NasmUrl* =
    "https://www.nasm.us/pub/nasm/releasebuilds/3.02/nasm-3.02.tar.xz"
  NasmSha256* =
    "87336eba53b4acfe917424ab5d500d2b0054d9f5148d35c2273ccf2cfb712f0d"
  NasmConfigureOptions* = @["--without-zlib"]
  NasmGroupOverflowFix* =
    "grep -q 'too many segments in a group' ./src/output/outobj.c || " &
    "perl -0pi -e 's{\\n(\\s+)for \\(seg = seghead; seg; seg = seg->next\\)" &
    "\\n(\\s+)if \\(!strcmp\\(seg->name, p\\)\\)}" &
    "{\\n$1if (grp->nentries >= GROUP_MAX) {" &
    "\\n$1    nasm_nonfatal(\"too many segments in a group\");" &
    "\\n$1    return DIRR_ERROR;\\n$1}" &
    "\\n$1for (seg = seghead; seg; seg = seg->next)" &
    "\\n$2if (!strcmp(seg->name, p))}" &
    " or die \"nasm: GROUP_MAX check did not apply\\n\"' " &
    "./src/output/outobj.c"
    ## Upstream commit 8890d723d0aa as one idempotent source edit.

package nasmSource:
  versions:
    "3.02":
      sourceRevision = "nasm-3.02"
      sourceUrl = "https://www.nasm.us/pub/nasm/releasebuilds/3.02/nasm-3.02.tar.xz"
      sourceRepository = "https://github.com/netwide-assembler/nasm"

  fetch:
    url: "https://www.nasm.us/pub/nasm/releasebuilds/3.02/nasm-3.02.tar.xz"
    sha256: "87336eba53b4acfe917424ab5d500d2b0054d9f5148d35c2273ccf2cfb712f0d"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## perl runs the source patch and the build's table generators.
    "perl >=5.32"
    "grep"

  config:
    discard

  executable nasm:
    ## ``bin/nasm``, the assembler.
    discard

  executable ndisasm:
    ## ``bin/ndisasm``, the disassembler.
    discard

  build:
    setCurrentOwningPackageOverride("nasmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = NasmConfigureOptions,
        srcPatches = @[NasmGroupOverflowFix])
      discard pkg.executable("nasm")
      discard pkg.executable("ndisasm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

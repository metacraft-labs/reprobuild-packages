## libjodycode from its upstream tagged source.
##
## The shared code library of jdupes: file and path wrappers, the jody_hash
## hash, and the `FICLONE` and link primitives jdupes deduplicates with.
## Built in the cloud sandbox (V2).
##
## ## What the pin is
##
## 4.3.1, the newest tag (2026-11-26; the header's `LIBJODYCODE_VER` is
## 4.3.1). Upstream publishes tags and no release files, so the fetch pins
## Codeberg's archive of tag `v4.3.1`. Upstream publishes no checksum: the
## SHA-256 was computed over the downloaded archive (2026-12-10), which is
## byte for byte `git archive --prefix=libjodycode/ v4.3.1 | gzip -n` of the
## tag. The pinned nixpkgs carries the same version from the same tag.
##
## ## What the build does
##
## The project ships a plain Makefile and no configure step. Its default
## target builds the man page, `libjodycode.so.4.3.1` (soname
## `libjodycode.so.4`) and `libjodycode.a`; `install` installs both
## libraries with their `.so.4` and `.so` links, `libjodycode.h` and
## `libjodycode.3.gz`. `PREFIX=/usr` is the only variable the recipe sets,
## as nixpkgs sets only `PREFIX`; `CFLAGS` and `LDFLAGS` are left to the
## Makefile, which appends its warnings, `-fPIC` and the soname to them.
## `linkfiles.c` includes `<linux/fs.h>` for `FICLONE`, so the kernel's
## userspace headers are a build dependency.
##
## ## Options
##
## Nixpkgs sets no build flags and Spack has no package for libjodycode, so
## the recipe declares no configuration options; upstream's Makefile knobs
## (`USE_LTO`, `HARDEN`, `NO_SIMD`, `DEBUG`) stay at their defaults.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibjodycodeVersion* = "4.3.1"
  LibjodycodeSourceRepository* = "https://codeberg.org/jbruchon/libjodycode"
  LibjodycodeSourceUrl* =
    LibjodycodeSourceRepository & "/archive/v" & LibjodycodeVersion & ".tar.gz"
  LibjodycodeSourceHash* =
    "c70befd45aabef1718f61dc9aa59051e5f20be6d26e33264fd895fd3507b50a7"
  LibjodycodeMakeVars* = [
    "PREFIX=/usr",
  ]
  LibjodycodeNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "gzip",
    "grep",
    "sed",
    "uname",
  ]
  LibjodycodeBuildDeps* = [
    "linux-headers >=4.19",
  ]

package libjodycodeSource:
  versions:
    "4.3.1":
      sourceRevision = "v" & LibjodycodeVersion
      sourceUrl = LibjodycodeSourceUrl
      sourceRepository = LibjodycodeSourceRepository

  fetch:
    url: LibjodycodeSourceUrl
    sha256: LibjodycodeSourceHash
    # Codeberg wraps the tree in one `libjodycode/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The default target compresses the man page with gzip.
    "gzip"
    ## The Makefile reads the version from `libjodycode.h` with grep and
    ## sed, and picks the x86_64 SIMD hash code from `uname -m` and the
    ## compiler's predefined macros (read with grep); a missing tool would
    ## silently drop the SIMD code.
    "grep"
    "sed"
    "uname"

  buildDeps:
    ## `<linux/fs.h>`, for `FICLONE`.
    "linux-headers >=4.19"

  config:
    discard

  library libjodycode:
    ## `libjodycode.so.4` and `libjodycode.a`, with `libjodycode.h`.
    discard

  build:
    setCurrentOwningPackageOverride("libjodycodeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LibjodycodeMakeVars,
        skipConfigure = true)
      discard pkg.library("libjodycode")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

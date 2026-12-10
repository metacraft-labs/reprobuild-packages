## libcaca built from its upstream release tarball.
##
## libcaca is the colour ASCII-art graphics library: it draws images and
## text canvases as coloured characters on a terminal. Besides the library
## (`libcaca.so`, `caca.pc`, `caca-config`) it installs `img2txt`, which
## converts an image to coloured text, the `cacaview` image viewer, and the
## `cacademo`, `cacafire`, `cacaplay`, `cacaclock` and `cacaserver` programs.
## toilet draws its banners through it.
##
## ## Source and digest
##
## 0.99.beta20 is upstream's newest release (upstream numbers every release
## since 2006 as a 0.99 beta). The fetch pins the release asset upstream
## attached to its GitHub release. Upstream publishes no checksum for it:
## the SHA-256 below was computed over the bytes downloaded from that URL
## when this recipe was written (2026-12-10, 1,099,916 bytes). The tarball
## carries a generated `configure`, so no autotools bootstrap runs (Nixpkgs
## builds the git tag and runs autoreconf instead).
##
## Build status: built in the cloud sandbox (V2).
##
## ## Patches
##
## Two upstream commits made after the release, applied in this order:
##
## * `patches/libcaca-fix-overflow-check.patch` is commit fb77acf
##   ("Prevent undefined behaviour in overflow check", CVE-2026-42046), the
##   patch Nixpkgs applies: `caca_resize` computed `width * height` before
##   checking it for overflow.
## * `patches/libcaca-common-image-alloc2d.patch` is commit 00d5a26
##   ("Redefine _caca_alloc2d in src/common-image.c"). Without Imlib2 the
##   programs' built-in image loader calls `_caca_alloc2d`, a library-internal
##   function no public header declares, which GCC 14 and later reject as an
##   implicit declaration. Nixpkgs never compiles that loader because it
##   builds with Imlib2.
##
## Each is applied with `git apply` from inside the extracted tree, with
## repository discovery stopped there so a checkout of this catalog is never
## taken for the patch's root, and skipped when the tree already carries it,
## so a configure rerun does not fail.
##
## ## Configuration
##
## As Nixpkgs builds it with `x11Support = false`, plus the bindings off:
## the ncurses driver for terminals and zlib for compressed font and canvas
## files. The X11, OpenGL and Cocoa drivers, the C++, C#, Java, Python and
## Ruby bindings, Imlib2 image loading and the documentation are switched
## off, and every autodetected feature is named so the result does not
## depend on what else the build host has. Without Imlib2, `img2txt` and
## `cacaview` read images through libcaca's built-in loader.
##
## Nixpkgs' one override, `x11Support` (on by default on Linux), is not
## offered: an X11 build needs libX11, libXext and an X11-enabled Imlib2 as
## build dependencies, and a terminal library has no use for them. Spack has
## no libcaca package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibcacaVersion* = "0.99.beta20"
  LibcacaSourceUrl* =
    "https://github.com/cacalabs/libcaca/releases/download/v" &
      LibcacaVersion & "/libcaca-" & LibcacaVersion & ".tar.gz"
  LibcacaSourceHash* =
    "8ad74babc63bf665b0b2378d95b4da65b7493c11bd9f3ac600517085b0c4acf2"
  LibcacaSourceRepository* = "https://github.com/cacalabs/libcaca"
  LibcacaPatches* = [
    "patches/libcaca-fix-overflow-check.patch",
    "patches/libcaca-common-image-alloc2d.patch",
  ]

proc libcacaPatchCommand*(patch: string): string =
  ## Applies one vendored patch inside the extracted tree, unless the tree
  ## already carries it.
  "( cd ./src && export GIT_CEILING_DIRECTORIES=\"$(dirname \"$PWD\")\" " &
    "GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null && " &
    "{ git apply -p1 --reverse --check ../" & patch & " 2>/dev/null || " &
    "git apply -p1 --whitespace=nowarn ../" & patch & "; } )"

const
  LibcacaConfigureOptions* = [
    "--disable-static",
    "--enable-ncurses",
    "--disable-slang",
    "--disable-x11",
    "--disable-gl",
    "--disable-cocoa",
    "--disable-win32",
    "--disable-conio",
    "--disable-vga",
    "--disable-kernel",
    "--enable-network",
    "--disable-imlib2",
    "--disable-cxx",
    "--disable-csharp",
    "--disable-java",
    "--disable-python",
    "--disable-ruby",
    "--disable-doc",
    "--disable-cppunit",
    "--disable-zzuf",
  ]
  LibcacaNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "pkg-config",
    "git",
  ]
  LibcacaBuildDeps* = [
    "ncurses >=6.0",
    "zlib",
  ]
  LibcacaExecutables* = [
    "img2txt",
    "cacaview",
    "cacademo",
    "cacafire",
    "cacaplay",
    "cacaclock",
    "cacaserver",
  ]

package libcacaSource:
  versions:
    "0.99.beta20":
      sourceRevision = "v" & LibcacaVersion
      sourceUrl = LibcacaSourceUrl
      sourceRepository = LibcacaSourceRepository

  fetch:
    url: LibcacaSourceUrl
    sha256: LibcacaSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## What the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## `configure` calls PKG_PROG_PKG_CONFIG before its optional probes.
    "pkg-config"
    ## Applies the vendored upstream patches.
    "git"

  buildDeps:
    ## The terminal output driver.
    "ncurses >=6.0"
    ## Compressed font and canvas files.
    "zlib"

  config:
    discard

  library libcaca:
    ## `libcaca.so.0`, its headers, `caca.pc` and `caca-config`.
    discard
  executable img2txt:
    discard
  executable cacaview:
    discard
  executable cacademo:
    discard
  executable cacafire:
    discard
  executable cacaplay:
    discard
  executable cacaclock:
    discard
  executable cacaserver:
    discard

  build:
    setCurrentOwningPackageOverride("libcacaSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LibcacaConfigureOptions,
        srcPatches = @[libcacaPatchCommand(LibcacaPatches[0]),
                       libcacaPatchCommand(LibcacaPatches[1])])
      discard pkg.library("libcaca")
      for name in LibcacaExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "zlib"

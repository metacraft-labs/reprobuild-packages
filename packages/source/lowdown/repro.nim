## lowdown, Kristaps Dzonsons' Markdown translator in C, from the upstream
## release.
##
## `lowdown` renders Markdown as HTML, groff man and ms, LaTeX, ODT, Gemini
## or terminal output, and `lowdown-diff` renders the difference between
## two documents. `liblowdown` is the same parser and renderers as a
## library; nix and other tools link it for their manual pages.
##
## Source: the release tarball from the upstream site. Upstream publishes a
## SHA-512 for it (`lowdown-3.2.1.tar.gz.sha512` beside the tarball), and
## the downloaded bytes match it. The SHA-256 below was computed over those
## same bytes; it equals the SHA-256 Homebrew's `lowdown` formula, FreeBSD's
## `textproc/lowdown` port and Void Linux's template pin for this tarball.
##
## Build status: built in the cloud sandbox (V2). A path-mode `repro build`
## of this recipe with GCC 15.2 and GNU make 4.4 installed `lowdown`, whose
## `--version` reports 3.2.1, `lowdown-diff` and `liblowdown.so.5`, and
## `lowdown` rendered a test document with the expected headings.
##
## ## Make dialect
##
## The Makefile is written for BSD make, and nixpkgs (`pkgs/by-name/lo/
## lowdown`), Homebrew and Void all build it with `bmake`. This catalog has
## no BSD make, and the build constructor drives GNU make, so the recipe
## translates the Makefile's only BSD-specific syntax, three conditional
## blocks (`.ifdef`, `.if $(VAR) == "value"`, `.else`, `.endif`), into the
## GNU equivalents (`ifdef`, `ifeq`, `else`, `endif`) before configuring.
## The blocks select macOS sandbox and library-name conventions and the
## optional shared link of the `lowdown` command, and keep the same meaning
## after the translation. `configure` itself is written for either make.
## GNU make warns that it ignores the prerequisite of one suffix rule
## (`.md.xml: lowdown`); that rule only builds the project's website.
##
## ## Options
##
## Configure arguments follow nixpkgs: the install prefix and the man pages
## under `share/man`. As in nixpkgs, `lowdown` links the static library
## (upstream's default `LINK_METHOD`), and the install installs the shared
## library, header, man(3) pages and `lowdown.pc` beside the commands. The
## configurables mirror nixpkgs' override arguments, with their names and
## defaults: `enableShared` (on) installs `liblowdown.so` and
## `enableStatic` (off) installs `liblowdown.a`. The
## make step cannot take a list of install targets, so the recipe appends
## one phony target to the Makefile whose prerequisites are the upstream
## install targets the configurables select.
##
## One change of this recipe's own: `configure.local` sets `HAVE_MD5=0`, so
## the build always uses lowdown's bundled MD5 code instead of linking a
## host's `libmd` when its header happens to be installed. nixpkgs gets the
## same result because its sandbox has no `libmd`. Spack has no lowdown
## package. The regression suite (nixpkgs' check target) is not run; the
## build here has no check step.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LowdownVersion* = "3.2.1"
  LowdownSourceUrl* =
    "https://kristaps.bsd.lv/lowdown/snapshots/lowdown-" & LowdownVersion &
    ".tar.gz"
  LowdownSourceHash* =
    "664afc7c00aadbaf16cdcf7dc464e64b529f432eba9dffc950acb0d55d1be90d"
  LowdownSourceRepository* = "https://github.com/kristapsdz/lowdown"
  LowdownConfigureOptions* = [
    "MANDIR=/usr/share/man",
  ]
  LowdownGnuMakeConditionals* =
    """sed -i -e 's/^\.ifdef /ifdef /' -e 's/^\.if \$(\([A-Z_]*\)) == "\([^"]*\)"$/ifeq ($(\1),\2)/' -e 's/^\.else$/else/' -e 's/^\.endif$/endif/' src/Makefile"""
    ## Rewrites the three BSD make conditional blocks in GNU make syntax.
  LowdownBundledMd5* = "printf 'HAVE_MD5=0\\n' > src/configure.local"
    ## Keeps the build on lowdown's bundled MD5 code.
  LowdownInstallTarget* = "install_selected"
  LowdownSharedConfigKey* = "package.lowdownSource.enableShared"
  LowdownStaticConfigKey* = "package.lowdownSource.enableStatic"
  LowdownNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
  ]

func lowdownInstallTargets*(enableShared, enableStatic: bool): seq[string] =
  ## The upstream install targets for one choice of the configurables.
  result = @["install"]
  if enableShared:
    result.add("install_shared")
  if enableStatic:
    result.add("install_static")

func lowdownInstallTargetPatch*(enableShared, enableStatic: bool): string =
  ## Appends the phony target that runs the selected install targets.
  "printf '\\n.PHONY: " & LowdownInstallTarget & "\\n" &
    LowdownInstallTarget & ": " &
    lowdownInstallTargets(enableShared, enableStatic).join(" ") &
    "\\n' >> src/Makefile"

func lowdownLibraryArtifacts*(enableShared, enableStatic: bool): seq[string] =
  ## The library artifact is harvested when either library is installed.
  if enableShared or enableStatic: @["libLowdown"] else: @[]

proc lowdownRequestedShared*(): bool =
  readConfigurable[bool](LowdownSharedConfigKey)

proc lowdownRequestedStatic*(): bool =
  readConfigurable[bool](LowdownStaticConfigKey)

package lowdownSource:
  versions:
    "3.2.1":
      sourceRevision = "VERSION_3_2_1"
      sourceUrl = LowdownSourceUrl
      sourceRepository = LowdownSourceRepository

  fetch:
    url: LowdownSourceUrl
    sha256: LowdownSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `configure` also runs `make` to read its default `CC` and `AR`.
    "make"
    "gcc >=11"
    ## Applies the Makefile edits and generates `lowdown.pc`.
    "sed"

  buildDeps:
    ## libc and libm only.
    discard

  config:
    ## Install `liblowdown.so`, as nixpkgs' `enableShared` does.
    enableShared: bool = true
    ## Install `liblowdown.a`, as nixpkgs' `enableStatic` does.
    enableStatic: bool = false

  library libLowdown:
    ## `liblowdown`, `lowdown.h` and `lowdown.pc`.
    discard

  executable lowdown:
    ## Renders Markdown as HTML, man, ms, LaTeX, ODT, Gemini or terminal text.
    discard

  executable `lowdown-diff`:
    ## Renders the difference between two Markdown documents.
    discard

  build:
    setCurrentOwningPackageOverride("lowdownSource")
    try:
      let enableShared = lowdownRequestedShared()
      let enableStatic = lowdownRequestedStatic()
      # `configure` writes `Makefile.configure` beside the sources and the
      # Makefile reads it from there, so the build runs in the source tree.
      # It takes `KEY=value` arguments instead of `--prefix=`.
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        prefixFlagFormat = "PREFIX=",
        configureOptions = @LowdownConfigureOptions,
        installTarget = LowdownInstallTarget,
        srcPatches = @[
          LowdownGnuMakeConditionals,
          LowdownBundledMd5,
          lowdownInstallTargetPatch(enableShared, enableStatic),
        ])
      for library in lowdownLibraryArtifacts(enableShared, enableStatic):
        discard pkg.library(library)
      discard pkg.executable("lowdown")
      discard pkg.executable("lowdown-diff")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

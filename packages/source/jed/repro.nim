## jed 0.99-19 built from the upstream release: John E. Davis's
## programmer's editor, written around S-Lang, with Emacs, EDT, WordStar,
## Brief and CUA emulations and drop-down menus on any terminal.
##
## ## Source and digest
##
## 0.99-19 is upstream's latest stable release; later work is published as
## `pre0.99.20` snapshots only. Upstream publishes no checksum file, only a
## detached signature (`jed-0.99-19.tar.bz2.asc`). The SHA-256 below was
## computed over the archive downloaded from jedsoft.org on 2026-12-10; the
## signature on those bytes verifies against John E. Davis's key
## AE96 2A02 D29B FE4A 4BB2  805F DE40 1E0D 5873 000A, and the unpacked tree
## has the NAR hash nixpkgs pins for the same release
## (`sha256-vzeX0P+2+IuKtrX+2lQDeJj7VMDS6XurD2pb2jhxy2Q=`).
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`
## against the slang recipe, after which the built `jed -batch` opens a
## file, appends a line and saves it.
##
## ## Build
##
## jedsoft's autoconf build, run in the source tree, against the catalog's
## S-Lang. It follows nixpkgs (`pkgs/by-name/je/jed`) with two deliberate
## differences: only the terminal editor is built -- nixpkgs also builds
## `xjed` against libX11/libXft and links gpm for console mouse support,
## neither of which this terminal-editor package takes on -- and nixpkgs'
## extra `rgrep` tool is not built. Spack has no jed package.
##
##   * S-Lang's directories are handed to configure explicitly, as the
##     slang recipe's install mirror (`sourcePackageInstallPath`): its probe
##     otherwise searches a fixed list of host directories and would find
##     the build machine's S-Lang, if any.
##   * `JED_ROOT` is `/usr/share/jed`, where `make install` puts the S-Lang
##     library (`site.sl`, the modes and the colour schemes) the editor
##     loads at start; the `JED_ROOT` environment variable overrides it at
##     run time.
##   * The configure probe that falls back to `-ltermcap` when the build
##     machine has no terminfo directory is pinned to terminfo, as in the
##     slang recipe; terminal handling is S-Lang's.
##   * `RPATH=` keeps configure's `-Wl,-R<slang lib dir>` (a directory on the
##     build machine) out of the binary; `libslang.so.2` is found in
##     `/usr/lib` at run time. (The engine's install mirror still sets a
##     RUNPATH of its own, as described in the slang recipe.)
##   * The Makefiles call `/bin/cp` and `/bin/rm` by absolute path; the
##     patch uses PATH, as nixpkgs does.
##   * In a parallel make, `make install` runs its binary and data directory
##     targets at once, and jedsoft's `mkinsdir.sh` (test, then `mkdir`)
##     fails when both create the same parent directory; the patch makes
##     its `mkdir` a `mkdir -p`. `makeJobs = 1` also asks for serial make,
##     as nixpkgs builds jed (it does not set `enableParallelBuilding`), but
##     the engine gives `make` a `-j` width of its own, which overrides the
##     `MAKEFLAGS` that `makeJobs` sets, so the patch is what keeps the
##     install safe.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  JedVersion* = "0.99-19"
  JedSourceUrl* =
    "https://www.jedsoft.org/releases/jed/jed-" & JedVersion & ".tar.bz2"
  JedSourceHash* =
    "97a339ce2fb0a446767ee550786e6914fa2e8cdbad39a402e48368cd0d6b5763"
  JedSourceRepository* = "https://github.com/jedsoft/jed"
  JedRoot* = "/usr/share/jed"
  JedNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "sed",
  ]
  JedBuildDeps* = [
    "slang >=2.3",
  ]
  JedSourcePatches* = [
    # Terminfo, never the build-host-dependent termcap fallback.
    "sed -i 's|^TERMCAP=-ltermcap$|TERMCAP=|' src/configure",
    "sed -i 's|/bin/cp|cp|; s|/bin/rm|rm|' src/src/Makefile.in src/autoconf/Makefile.in",
    # Two install targets may create the same parent directory at once.
    "sed -i 's|mkdir \"$pathcomp\"|mkdir -p \"$pathcomp\"|' src/autoconf/mkinsdir.sh",
  ]
  JedMakeVars* = [
    "RPATH=",
  ]

proc slangDir*(subdir: string): string =
  ## `usr/<subdir>` in the install mirror of the catalog's slang recipe.
  sourcePackageInstallPath("slang", "usr", subdir)

proc jedConfigureOptions*(): seq[string] =
  ## The configure options, in order.
  @[
    "--without-x",
    "--disable-xft",
    "--disable-gpm",
    "--with-slanginc=" & slangDir("include"),
    "--with-slanglib=" & slangDir("lib"),
    "JED_ROOT=" & JedRoot,
  ]

package jedSource:
  versions:
    "0.99-19":
      sourceRevision = JedVersion
      sourceUrl = JedSourceUrl
      sourceRepository = JedSourceRepository

  fetch:
    url: JedSourceUrl
    sha256: JedSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## The source patches.
    "sed"

  buildDeps:
    ## `slang.h` and `libslang.so`; the catalog builds 2.3.3.
    "slang >=2.3"

  config:
    discard

  executable jed:
    ## The terminal editor; `make install` also links `jed-script` to it
    ## and installs its S-Lang library under `share/jed`.
    discard

  build:
    setCurrentOwningPackageOverride("jedSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = jedConfigureOptions(),
        # Serial, as nixpkgs builds it; the engine may still widen make,
        # hence the mkinsdir.sh patch (see above).
        makeJobs = 1,
        makeVars = @JedMakeVars,
        srcPatches = @JedSourcePatches)
      discard pkg.executable("jed")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "slang >=2.3"

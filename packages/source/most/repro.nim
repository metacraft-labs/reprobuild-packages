## most 5.2.0 built from the upstream release: John E. Davis's terminal
## pager, built on S-Lang, which views several files in split windows, scrolls
## sideways and shows binary files.
##
## ## Source and digest
##
## The archive is upstream's release on jedsoft.org. Upstream publishes no
## checksum file, only a detached signature (`most-5.2.0.tar.gz.asc`). The
## SHA-256 below was computed over the archive downloaded on 2026-12-10; the
## signature on those bytes verifies against John E. Davis's key
## 6408 3373 E9E1 DE99 7EBB  E778 4B82 D0B8 2930 237D, and the digest equals
## the one nixpkgs records for the same file.
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`
## against the slang recipe, after which `most --version` prints
## `MOST version 5.2.0 (S-Lang version 2.3.3)`.
##
## ## Build
##
## jedsoft's autoconf build, run in the source tree, against the catalog's
## S-Lang, as nixpkgs builds it (`pkgs/by-name/mo/most`). Spack has no most
## package.
##
##   * S-Lang's directories are handed to configure explicitly, as the
##     slang recipe's install mirror, as in the jed recipe.
##   * The configure probe that falls back to `-ltermcap` when the build
##     machine has no terminfo directory is pinned to terminfo. (nixpkgs
##     rewrites `-ltermcap` to `-lncurses` for the same probe.)
##   * `RPATH=` keeps configure's `-Wl,-R<slang lib dir>` (a directory on the
##     build machine) out of the binary; `libslang.so.2` is found in
##     `/usr/lib` at run time. (The engine's install mirror still sets a
##     RUNPATH of its own, as described in the slang recipe.)
##   * The Makefiles call `/bin/cp` and `/bin/rm` by absolute path; the
##     patch uses PATH, as nixpkgs does. It also installs the binary without
##     `install -s`, which would exec `strip`: stripping is left to whatever
##     packages the output.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  MostVersion* = "5.2.0"
  MostSourceUrl* =
    "https://www.jedsoft.org/releases/most/most-" & MostVersion & ".tar.gz"
  MostSourceHash* =
    "9455aeb8f826fa8385c850dc22bf0f22cf9069b3c3423fba4bf2c6f6226d9903"
  MostSourceRepository* = "https://github.com/jedsoft/most"
  MostNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "sed",
  ]
  MostBuildDeps* = [
    "slang >=2.3",
  ]
  MostSourcePatches* = [
    # Terminfo, never the build-host-dependent termcap fallback.
    "sed -i 's|^TERMCAP=-ltermcap$|TERMCAP=|' src/configure",
    "sed -i 's|/bin/cp|cp|; s|/bin/rm|rm|' src/src/Makefile.in src/autoconf/Makefile.in",
    "sed -i 's|$(INSTALL) -s $(OBJDIR)/most|$(INSTALL) $(OBJDIR)/most|' src/src/Makefile.in",
  ]
  MostMakeVars* = [
    "RPATH=",
  ]

proc slangDir*(subdir: string): string =
  ## `usr/<subdir>` in the install mirror of the catalog's slang recipe.
  sourcePackageInstallPath("slang", "usr", subdir)

proc mostConfigureOptions*(): seq[string] =
  ## The configure options, in order.
  @[
    "--without-x",
    "--with-slanginc=" & slangDir("include"),
    "--with-slanglib=" & slangDir("lib"),
  ]

package mostSource:
  versions:
    "5.2.0":
      sourceRevision = "v" & MostVersion
      sourceUrl = MostSourceUrl
      sourceRepository = MostSourceRepository

  fetch:
    url: MostSourceUrl
    sha256: MostSourceHash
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

  executable most:
    ## The pager, with its manual page and documentation.
    discard

  build:
    setCurrentOwningPackageOverride("mostSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = mostConfigureOptions(),
        makeVars = @MostMakeVars,
        srcPatches = @MostSourcePatches)
      discard pkg.executable("most")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "slang >=2.3"

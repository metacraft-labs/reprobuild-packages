## S-Lang 2.3.3 built from the upstream release: the interpreter and
## terminal-screen library that the jed editor and the most pager are written
## against, with `slsh`, the S-Lang shell.
##
## ## Source and digest
##
## The archive is upstream's release on jedsoft.org. Upstream publishes no
## checksum file, only a detached signature (`slang-2.3.3.tar.bz2.asc`). The
## SHA-256 below was computed over the archive downloaded on 2026-12-10; the
## signature on those bytes verifies against John E. Davis's key
## 6408 3373 E9E1 DE99 7EBB  E778 4B82 D0B8 2930 237D, and the digest equals
## the one nixpkgs and Spack record for the same file.
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`
## against the catalog's libpng, zlib and pcre recipes, after which
## `slsh --version` reports S-Lang 2.3.3.
##
## ## Build
##
## jedsoft's own autoconf build, run in the source tree. The choices follow
## nixpkgs (`pkgs/by-name/sl/slang`):
##
##   * the PNG and zlib modules link the catalog's libpng and zlib, as in
##     nixpkgs. The PCRE module links the catalog's PCRE1 (`pcre`), which
##     nixpkgs turns off (`--without-pcre`); here it is on because PCRE1 is
##     already in this catalog for the Nim compiler, so the module costs no
##     new library. The Oniguruma module stays off: Oniguruma is not a
##     nixpkgs input either, and no catalog recipe provides it. The iconv
##     module is built against the C library's `iconv`, as in nixpkgs on
##     Linux (which adds `libiconv` on Darwin only): `--without-iconv` only
##     stops configure looking for a separate GNU `libiconv`, and its
##     fallback then finds `iconv` in glibc, so the module links nothing
##     beyond libc.
##   * `slsh` keeps slang's own line editor, upstream's default. (nixpkgs
##     passes `--with-readline=<dir>`, which configure reads as "not gnu", so
##     its `slsh` uses the same editor.)
##   * the library directories are handed to configure explicitly, as the
##     install mirrors of the libpng, zlib and pcre recipes
##     (`sourcePackageInstallPath`, as gettext and gtk4 do). The module
##     probes otherwise search a fixed list of host directories
##     (`/usr/include`, `/usr/local/include`, ...), which would find the
##     build machine's headers instead of the declared dependencies, or
##     drop the module when there are none.
##   * configure appends every module library directory to `RPATH`, which
##     would bake those build-machine mirror paths into `slsh` and the
##     modules. `SlangMakeVars` clears it, as the jed and most recipes do:
##     installed, the libraries sit in the loader's default `/usr/lib`.
##     (The engine's install mirror then sets each ELF's RUNPATH itself,
##     `$ORIGIN` and the dependency mirrors, so that the mirror runs in
##     place; that RUNPATH is the engine's, not this build's.)
##   * serial make is asked for, as Spack builds it (`parallel = False`).
##     The engine currently gives `make` a `-j` width of its own, which
##     overrides the `MAKEFLAGS` that `makeJobs` sets (see the jed recipe);
##     the sandbox build passed under it.
##
## ## Terminfo
##
## slang reads the terminfo database itself; it does not link ncurses.
## Upstream's configure decides between terminfo and termcap by looking for
## a terminfo directory ON THE BUILD MACHINE, and falls back to linking
## `-ltermcap` when it finds none, so the result would depend on the host.
## `SlangSourcePatches` makes it always choose terminfo, and
## `SlangMakeVars` compiles in `/usr/share/terminfo`, where this catalog's
## ncurses installs its database, as the first directory searched. Upstream's
## built-in list (`/etc/terminfo`, `/usr/share/terminfo`, `/lib/terminfo`,
## ...) and `$TERMINFO` still apply after it. nixpkgs pins the same probe to
## its ncurses store path for the same reason.
##
## `src/Makefile.in` calls `/bin/ln` by absolute path; the patch calls `ln`
## from PATH, as nixpkgs does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  SlangVersion* = "2.3.3"
  SlangSourceUrl* =
    "https://www.jedsoft.org/releases/slang/slang-" & SlangVersion & ".tar.bz2"
  SlangSourceHash* =
    "f9145054ae131973c61208ea82486d5dd10e3c5cdad23b7c4a0617743c8f5a18"
  SlangSourceRepository* = "git://git.jedsoft.org/git/slang.git"
  SlangTerminfoDir* = "/usr/share/terminfo"
    ## Where the catalog's ncurses installs the terminfo database.
  SlangNativeBuildDeps* = [
    ## What the generated configure and its config.status run
    ## (`test_autotools_configure_tools.nim`).
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "sed",
  ]
  SlangBuildDeps* = [
    "libpng >=1.6",
    "zlib >=1.2.11",
    "pcre >=8.45",
  ]
  SlangSourcePatches* = [
    # Terminfo, never the build-host-dependent termcap fallback.
    "sed -i 's|^TERMCAP=-ltermcap$|TERMCAP=|' src/configure",
    "sed -i 's|/bin/ln -sf|ln -sf|' src/src/Makefile.in",
  ]
  SlangMakeVars* = [
    "MISC_TERMINFO_DIRS=" & SlangTerminfoDir,
    # Drops configure's RPATH, the module library directories.
    "RPATH=",
  ]

proc slangDependencyDir*(packageName, subdir: string): string =
  ## `usr/<subdir>` in the install mirror of the catalog recipe that builds
  ## `packageName`.
  sourcePackageInstallPath(packageName, "usr", subdir)

proc slangConfigureOptions*(): seq[string] =
  ## The configure options, in order.
  @[
    "--without-x",
    "--without-onig",
    "--without-iconv",
    "--with-terminfo=default",
    "--with-readline=slang",
    "--with-pnginc=" & slangDependencyDir("libpng", "include"),
    "--with-pnglib=" & slangDependencyDir("libpng", "lib"),
    "--with-zinc=" & slangDependencyDir("zlib", "include"),
    "--with-zlib=" & slangDependencyDir("zlib", "lib"),
    "--with-pcreinc=" & slangDependencyDir("pcre", "include"),
    "--with-pcrelib=" & slangDependencyDir("pcre", "lib"),
  ]

package slangSource:
  versions:
    "2.3.3":
      sourceRevision = SlangVersion
      sourceUrl = SlangSourceUrl
      sourceRepository = SlangSourceRepository

  fetch:
    url: SlangSourceUrl
    sha256: SlangSourceHash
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
    ## The `png` module (`png.h`, `-lpng`).
    "libpng >=1.6"
    ## The `zlib` module (`zlib.h`, `-lz`).
    "zlib >=1.2.11"
    ## The `pcre` module: PCRE1 (`pcre.h`, `-lpcre`).
    "pcre >=8.45"

  config:
    discard

  library libslang:
    ## `libslang.so.2`, `slang.h`, `slcurses.h` and `slang.pc`.
    discard

  executable slsh:
    ## The S-Lang shell, with its library under `share/slsh` and the
    ## modules under `lib/slang/v2/modules`.
    discard

  build:
    setCurrentOwningPackageOverride("slangSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = slangConfigureOptions(),
        makeJobs = 1,
        makeVars = @SlangMakeVars,
        srcPatches = @SlangSourcePatches)
      discard pkg.library("libslang")
      discard pkg.executable("slsh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The modules load these at run time.
    "libpng >=1.6"
    "zlib >=1.2.11"
    "pcre >=8.45"

## GNU GLOBAL — from-source realization of the `global` package.
##
## Source: the 6.7 release tarball from ftp.gnu.org. It ships a generated
## `configure` script and the generated parser sources (the flex and bison
## outputs and the gperf keyword tables are committed C files, newer than
## their inputs), so the build needs no flex, bison, gperf or autoreconf.
## The SHA-256 below was computed over the tarball downloaded from
## ftp.gnu.org; the same bytes verify against upstream's detached signature
## `global-6.7.tar.gz.sig` (key 7DBA3739EB138CA75E6CA55E2AF9977BDA5E41B1 from
## the GNU keyring).
##
## Status: waits on the catalog's ncurses building with GCC 15. At this
## catalog revision the ncurses recipe fails to build with GCC 15 (its C++
## binding does not compile), so this recipe cannot build here yet; it
## lands with that dependency open, like the other ncurses consumers.
##
## Evidence so far: built with the engine on x86_64 Linux (`repro build
## packages/source/global`, tools from PATH, the catalog's ctags built from
## its recipe) against the catalog's ncurses built with a LOCAL change,
## `--without-cxx-binding`, which is NOT part of this recipe or the
## catalog. Building against the Nix arm's ncurses instead fails: its
## headers are not found (`ncurses.h: No such file or directory`). With the
## local ncurses, `gtags-cscope` links libncursesw and libtinfow from it.
## The installed `gtags.conf` carries `ctagscom=ctags` and names the plugin
## as `$libdir/gtags/universal-ctags.la`, with `$libdir` compiled in as
## `/usr/lib`, so the universal-ctags label works when GLOBAL is installed
## at `/usr`; the build tree was checked by pointing `GTAGSCONF` at a copy
## of `gtags.conf` with the plugin path rewritten to the tree. That way,
## `gtags --gtagslabel=universal-ctags` with the catalog's ctags on PATH
## indexes C and Python sources through the plugin parser, and fails with
## "cannot execute 'ctags'" when no ctags is on PATH.
##
## Prior art: Nixpkgs `pkgs/by-name/gl/global/package.nix` and Spack
## `_global/package.py`. Mirrored:
##
## * `gtags-cscope` is built against ncurses, as in both (the `cscope`
##   configurable below, default on). GLOBAL's configure links a plain
##   `-lncurses`; the catalog's ncurses is the wide-character build with the
##   terminfo library split out (`libncursesw` + `libtinfow`), so the link
##   line is rewritten to `-lncursesw -ltinfow` — the same adaptation as
##   Spack's `global-ncurse.patch`, which adds the split-out tinfo library.
##   `--with-ncurses=/usr` selects ncurses without probing fixed host paths;
##   the headers and libraries come from the declared `ncurses` dependency
##   through the compiler's search path.
## * Nixpkgs' `--with-sqlite3` (the `sqlite3` configurable below), which
##   compiles the SQLite copy bundled in the tarball for `gtags --sqlite3`.
##   Default off, as in Spack: the bundled copy is SQLite 3.8.7.1 from 2014.
##
## Deviations:
##
## * `--with-included-ltdl` builds the libltdl copy shipped in the tarball
##   instead of probing the build host for an installed one.
## * `--with-posix-sort=no`: configure would otherwise bake the absolute
##   path of the first `sort` on the build host's PATH into the binaries
##   (Nixpkgs bakes its coreutils path); GLOBAL then uses its internal sort.
## * `--with-universal-ctags=ctags` and `--with-exuberant-ctags=no`.
##   Without them configure walks the build host's PATH for a `ctags` and
##   bakes the absolute path it finds (or nothing) into the plugin parser
##   and the installed `gtags.conf`. Nixpkgs passes its own ctags store
##   path. Here the bare name `ctags` is compiled in and written as
##   `ctagscom=ctags`; the plugin starts it with `execvp`, so the `ctags`
##   on PATH when `gtags --gtagslabel=universal-ctags` runs is used (the
##   catalog's `ctags`, a runtime dependency below). The Exuberant Ctags
##   label is left without a command: Exuberant Ctags is unmaintained and
##   the catalog's `ctags` is Universal Ctags.
## * `ac_cv_path_PERL=/usr/bin/perl` and `ac_cv_path_LID=no`: configure
##   would otherwise bake the absolute path of the first `perl` (the
##   shebang of the installed `global.cgi` and `completion.cgi`) and `lid`
##   (global's `--idutils` fallback) on the build host's PATH into the
##   output. With `LID` set to `no`, global finds `lid` on PATH at run time.
## * No Emacs Lisp or Pygments wrappers (Nixpkgs' post-install steps).
## * After the ncurses link patch edits `configure`, its release timestamp
##   is restored, so `make install` keeps the shipped `global.info` instead
##   of regenerating it with makeinfo.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GlobalVersion* = "6.7"
  GlobalUrl* = "https://ftp.gnu.org/gnu/global/global-" & GlobalVersion &
    ".tar.gz"
  GlobalSha256* =
    "fdab590c9bda2d68d55e99c51c7e60c2c8595ae4dcebab9bbbb0795f2a5c8bf7"

  GlobalCscopeConfigKey* = "package.globalSource.cscope"
    ## Key of the `cscope` configurable: build `gtags-cscope` (needs ncurses).
  GlobalSqlite3ConfigKey* = "package.globalSource.sqlite3"
    ## Key of the `sqlite3` configurable: the bundled SQLite tag format.

  GlobalNcursesLinkPatch* =
    "sed -i" &
    " -e 's|CURSES_LIBS=\"$LIBS -L$withval/lib -lncurses\"|CURSES_LIBS=\"$LIBS -lncursesw -ltinfow\"|'" &
    " -e 's|CURSES_INCLUDEDIR=\"-I$withval/include\"|CURSES_INCLUDEDIR=\"\"|'" &
    " src/configure"
    ## Rewrites the `--with-ncurses=DIR` branch of configure to link the
    ## catalog's wide-character ncurses and its split-out terminfo library.
  GlobalNcursesLinkCheck* =
    "grep -q -e 'CURSES_LIBS=\"$LIBS -lncursesw -ltinfow\"' src/configure"
    ## Fails the configure step if a future configure no longer matches.
  GlobalConfigureMtimeRestore* = "touch -r src/aclocal.m4 src/configure"
    ## Gives the patched configure back the release's timestamp (the one it
    ## shares with aclocal.m4). The doc Makefile's `stamp-vti` depends on
    ## configure, so a newer configure makes `make install` rebuild
    ## `global.info` with makeinfo, which the build does not have.

func globalConfigureOptions*(cscope, sqlite3: bool): seq[string] =
  ## The configure flags for the given feature selection. Pure, so the build
  ## block and the contract test cannot disagree.
  result = @[
    "--with-included-ltdl",
    "--with-posix-sort=no",
    # Bare command names, looked up on PATH at run time (see the header).
    "--with-universal-ctags=ctags",
    "--with-exuberant-ctags=no",
    # Fixed values instead of configure's PATH probes (see the header).
    "ac_cv_path_PERL=/usr/bin/perl",
    "ac_cv_path_LID=no",
  ]
  if cscope:
    result.add("--with-ncurses=/usr")
  else:
    result.add("--disable-gtagscscope")
  if sqlite3:
    result.add("--with-sqlite3")

func globalSourcePatches*(cscope: bool): seq[string] =
  ## Commands run in the recipe root before configure.
  if cscope:
    @[GlobalNcursesLinkPatch, GlobalNcursesLinkCheck,
      GlobalConfigureMtimeRestore]
  else:
    @[]

proc globalCscopeRequested*(): bool =
  readConfigurable[bool](GlobalCscopeConfigKey)

proc globalSqlite3Requested*(): bool =
  readConfigurable[bool](GlobalSqlite3ConfigKey)

package globalSource:

  versions:
    "6.7":
      sourceRevision = "6.7"
      sourceUrl = "https://ftp.gnu.org/gnu/global/global-6.7.tar.gz"
      sourceRepository = "https://cvs.savannah.gnu.org/viewvc/global/global/"

  fetch:
    url: "https://ftp.gnu.org/gnu/global/global-6.7.tar.gz"
    sha256: "fdab590c9bda2d68d55e99c51c7e60c2c8595ae4dcebab9bbbb0795f2a5c8bf7"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # The generated configure script and the ncurses link patch.
    "sed"
    "grep"
    "awk"

  buildDeps:
    # gtags-cscope's terminal interface (the `cscope` configurable).
    "ncurses >=6.0"

  config:
    ## `cscope` maps to `--with-ncurses` / `--disable-gtagscscope`;
    ## `sqlite3` adds `--with-sqlite3`. ncurses stays declared either way.
    cscope: bool = true
    sqlite3: bool = false

  executable global:
    discard

  executable gtags:
    discard

  executable htags:
    ## The hypertext generator. `gtags-cscope`, `globash`, `gozilla`,
    ## `htags-server`, the parser plugins under `lib/gtags` and the manuals
    ## are published through the install tree.
    discard

  build:
    setCurrentOwningPackageOverride("globalSource")
    try:
      let cscope = globalCscopeRequested()
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = globalConfigureOptions(
          cscope = cscope, sqlite3 = globalSqlite3Requested()),
        srcPatches = globalSourcePatches(cscope))
      discard pkg.executable("global")
      discard pkg.executable("gtags")
      discard pkg.executable("htags")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `gtags-cscope` links the shared `libncursesw` and `libtinfow` (the
    # catalog's ncurses builds no static libraries). Declared whether or not
    # the `cscope` configurable is on, like the build dependency above.
    "ncurses >=6.0"
    # The command the universal-ctags plugin parser runs (`ctagscom=ctags`).
    "ctags"

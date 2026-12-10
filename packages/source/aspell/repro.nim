## ``aspell`` -- GNU Aspell 0.60.8.3, the spell-checking library
## (``libaspell``, ``libpspell``) and the ``aspell`` command-line checker,
## built from the upstream release tarball.
##
## Aspell is what older tools and Enchant's fallback back end check
## spelling with. It ships no word lists: dictionaries are separate
## packages (``aspell-en`` here) that install into the directory this build
## compiles in, ``/usr/lib/aspell-0.60`` (upstream's default
## ``LIBDIR/aspell-0.60`` for both the dictionary and the data directory).
##
## Digest: the SHA-256 of the bytes downloaded from ftp.gnu.org when this
## recipe was written (2026-12-10). GNU publishes only a detached signature
## for this file, no checksum; the signature verified against the GNU
## keyring (Kevin Atkinson's key), and Nixpkgs records the same digest.
## 0.60.8.3 is the release that fixes the 2026 memory-safety CVEs in the
## affix and suggestion code.
##
## Build verification: built in the cloud sandbox (V2) only if the commit
## that adds this recipe says so; otherwise not built.
##
## Prior art mirrored: Nixpkgs ``pkgs/development/libraries/aspell`` and
## Spack ``aspell/package.py``. Both build with perl (it generates
## ``gen/dirs.h`` and the static filter table) and link ncurses for the
## interactive ``aspell check`` screen; both carry a patch that hides the
## ``aerror_*`` extern declarations of ``aspell.h`` from C++ (Spack's
## ``fix_cpp.patch``, Nixpkgs' ``clang.patch``), applied here as the same
## two-line edit. Nixpkgs' ``searchNixProfiles`` option is Nix-store
## specific and has no counterpart here.
##
## Options (``config:``): ``curses`` (default on, as in both) selects the
## ncurses screen of ``aspell check`` over upstream's plain-termios
## fallback; ``nls`` (default on, as in Nixpkgs) installs the message
## catalogues. This catalog's ncurses is built ``--with-termlib``, so the
## terminfo half lives in ``libtinfow`` and is linked explicitly, as the
## ``nano`` recipe does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AspellVersion* = "0.60.8.3"
  AspellSourceUrl* =
    "https://ftp.gnu.org/gnu/aspell/aspell-" & AspellVersion & ".tar.gz"
  AspellSourceHash* =
    "0534eae11132405120d11e46bf595bd5dd189bc124ba77a5dd6aae861b48a162"
  AspellSourceRepository* = "https://github.com/GNUAspell/aspell"
  AspellDictDir* = "/usr/lib/aspell-0.60"
    ## Where dictionaries and language data are looked up (upstream's
    ## default ``pkglibdir`` and ``pkgdatadir`` for prefix ``/usr``).
  AspellCxxGuardPatch* =
    "sed -i -e '/ errors \\*\\*\\*/a #ifndef __cplusplus' " &
    "-e '/ aerror_invalid_expression;$/a #endif' " &
    "src/interfaces/cc/aspell.h"
    ## Spack's ``fix_cpp.patch`` / Nixpkgs' ``clang.patch``: the
    ## ``aerror_*`` constants are declared ``extern const`` for C only.
  AspellNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "sed",
    "make",
    "gcc >=11",
    "perl >=5.32",
  ]
  AspellBuildDeps* = [
    "ncurses >=6.0",
  ]

proc aspellConfigureOptions*(curses, nls: bool): seq[string] =
  ## The configure flags for one choice of the two options.
  result = @[
    "--disable-static",
    "--enable-pkglibdir=" & AspellDictDir,
    "--enable-pkgdatadir=" & AspellDictDir,
  ]
  if curses:
    result.add("LIBS=-ltinfow")
  else:
    result.add("--disable-curses")
  if not nls:
    result.add("--disable-nls")

package aspellSource:
  versions:
    "0.60.8.3":
      sourceRevision = "rel-" & AspellVersion
      sourceUrl = AspellSourceUrl
      sourceRepository = AspellSourceRepository

  fetch:
    url: AspellSourceUrl
    sha256: AspellSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## What the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    ## The C++ guard edit applied before configure.
    "sed"
    "make"
    "gcc >=11"
    ## `gen/mk-dirs_h.pl` and `gen/mk-static-filter.pl` run at build time.
    "perl >=5.32"

  buildDeps:
    ## `aspell check`'s screen handling (`ncursesw/curses.h`).
    "ncurses >=6.0"

  config:
    ## Use ncurses for the interactive `aspell check` screen.
    curses: bool = true
    ## Install the translated messages.
    nls: bool = true

  library libAspell:
    ## `libaspell.so.15` and `libpspell.so.15`, with `aspell.h` and
    ## `pspell/pspell.h`.
    discard

  executable aspell:
    ## The `aspell` checker; `prezip-bin` and `word-list-compress`, which
    ## dictionary builds run, are installed beside it.
    discard

  build:
    setCurrentOwningPackageOverride("aspellSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = aspellConfigureOptions(
          readConfigurable[bool]("package.aspellSource.curses"),
          readConfigurable[bool]("package.aspellSource.nls")),
        srcPatches = @[AspellCxxGuardPatch])
      discard pkg.library("libAspell")
      discard pkg.executable("aspell")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"

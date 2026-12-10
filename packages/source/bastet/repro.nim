## Bastet built from its upstream release.
##
## Bastet ("bastard Tetris") is a falling-blocks game for the terminal whose
## block chooser picks the worst piece for you.
##
## Upstream publishes tags only, no release assets. The fetch pins the copy
## of the 0.43.2 tag archive that Debian keeps unmodified as
## `bastet_0.43.2.orig.tar.gz`, because GitHub's archive endpoint was not
## reachable from the build host this recipe was written on. The SHA-256 is
## the one Debian records for that file in `bastet_0.43.2-5.dsc`; FreeBSD
## ports and Homebrew record the same digest for the GitHub tag archive,
## and the bytes downloaded from Debian match it. Build status: not built.
##
## The project ships a plain Makefile with no configure step and no install
## target. The source patches:
##
## * replace the TR1 `unordered_set` Boost removed in 1.65 with
##   `boost::unordered_set`, as upstream did after the release (commit
##   0e03f8d4d6bc6949cf1c447e632ce0d1b98c4be1);
## * pass the strings `Ui.cpp` prints through a `"%s"` format, the fix for
##   ncurses 6.3's format checks proposed upstream (pull request 21,
##   commit 54a6d127351ea2c62f50efafe97c5b02e23e86a7);
## * link `-lncursesw -ltinfow` instead of `-lncurses`: the catalog's
##   ncurses is the wide-character build with a separate terminfo library
##   and installs no `libncurses.so`;
## * append an install target for the program and its man page, the files
##   Nixpkgs installs.
##
## Scores. The game writes a shared `/var/games/bastet.scores2` only if that
## file already exists and is writable, which the package does not arrange;
## otherwise it keeps each user's scores in `~/.bastetscores`, and its key
## bindings in `~/.bastetrc`.
##
## Nixpkgs (`pkgs/by-name/ba/bastet`) applies the same two upstream fixes
## and installs the same two files. Neither Nixpkgs nor Spack exposes build
## options for this package, so `config:` is empty.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BastetVersion* = "0.43.2"
  BastetSourceRepository* = "https://github.com/fph/bastet"
  BastetUpstreamArchiveUrl* =
    BastetSourceRepository & "/archive/refs/tags/" & BastetVersion & ".tar.gz"
  BastetSourceUrl* =
    "https://deb.debian.org/debian/pool/main/b/bastet/bastet_" &
      BastetVersion & ".orig.tar.gz"
  BastetSourceHash* =
    "f219510afc1d83e4651fbffd5921b1e0b926d5311da4f8fa7df103dc7f2c403f"
  BastetSourcePatches* = [
    # Boost removed TR1 in 1.65 (upstream commit 0e03f8d).
    "sed -i -e 's|#include <boost/tr1/tr1/unordered_set>|" &
      "#include <boost/unordered_set.hpp>|' -e '/^#include <set>$/d' " &
      "-e 's|std::tr1::unordered_set<Vertex>|boost::unordered_set<Vertex>|' " &
      "./src/BastetBlockChooser.hpp",
    # Print strings through a "%s" format (upstream pull request 21).
    "sed -i 's/\\(mvwprintw([^,]*,[^,]*,[^,]*,\\)\\([^\",)]*\\.c_str()\\)/" &
      "\\1\"%s\",\\2/' ./src/Ui.cpp",
    # Link the wide-character ncurses and its terminfo library.
    "sed -i 's/-lncurses /-lncursesw -ltinfow /' ./src/Makefile",
    # Upstream's Makefile has no install target.
    "grep -q '^install:' ./src/Makefile || printf '\\ninstall: bastet\\n" &
      "\\tmkdir -p $(DESTDIR)/usr/bin $(DESTDIR)/usr/share/man/man6\\n" &
      "\\tcp -f bastet $(DESTDIR)/usr/bin/\\n" &
      "\\tcp -f bastet.6 $(DESTDIR)/usr/share/man/man6/\\n' >> ./src/Makefile",
  ]
  BastetNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "grep",
    "mkdir",
    "cp",
  ]
  BastetBuildDeps* = [
    "ncurses >=6.0",
    "boost",
  ]

package bastetSource:
  versions:
    "0.43.2":
      sourceRevision = BastetVersion
      sourceUrl = BastetUpstreamArchiveUrl
      sourceRepository = BastetSourceRepository

  fetch:
    url: BastetSourceUrl
    sha256: BastetSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The source patches edit the sources with sed and check the Makefile
    ## with grep before appending the install target, which runs mkdir and
    ## cp.
    "sed"
    "grep"
    "mkdir"
    "cp"

  buildDeps:
    "ncurses >=6.0"
    ## Boost.Unordered (headers) and the shared Boost.ProgramOptions library.
    "boost"

  config:
    discard

  executable bastet:
    discard

  build:
    setCurrentOwningPackageOverride("bastetSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        srcPatches = @BastetSourcePatches)
      discard pkg.executable("bastet")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "boost"

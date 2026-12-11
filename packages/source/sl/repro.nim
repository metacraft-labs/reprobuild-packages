## sl built from the upstream 5.02 release.
##
## sl ("steam locomotive") runs an ncurses train across the terminal when
## `ls` is mistyped.
##
## ## Source and digest
##
## 5.02 is the newest release of Toyoda Masashi's sl, and the version
## Debian, Fedora, Gentoo, Alpine, FreeBSD, Homebrew and Spack ship.
## Upstream publishes tags only, no tarball, checksum or signature. The
## fetch reads Debian's copy of the 5.02 tag archive, `sl_5.02.orig.tar.gz`
## (its pax header names the tag commit,
## 0fd8d6f6484cddc2b58ffa501b9ae0bf0b3f0742). The SHA-256 below is of bytes
## downloaded from Debian for this recipe; it equals the value Debian's
## `sl_5.02-1.dsc` records and the one Spack pins for the GitHub archive.
##
## Nixpkgs packages the eyJhb fork instead (5.05, which adds `-e`, `-d`,
## `-w`, `-N`, `-G` and `-v`); that fork is not the upstream release line.
##
## Built in the cloud sandbox (V2): `repro build` in path mode against the
## catalog's `ncurses` built from source. The binary links `libncursesw`
## and `libtinfow` and runs its train across a terminal.
##
## ## Build
##
## A one-rule Makefile with no install target, built as Spack builds it
## (`MakefilePackage`, upstream `CFLAGS=-O`). Two adjustments are applied to
## upstream's Makefile before it is copied into the build directory:
##
## * The link line names `-lncurses`; the catalog's ncurses is the
##   wide-character build with a separate terminfo library, so it becomes
##   `-lncursesw -ltinfow`, the libraries the `ncurses` build dependency's
##   search paths resolve.
## * A `repro_install` rule installs what Nixpkgs installs: `sl` and the
##   English and Japanese man pages. The Japanese page goes to
##   `share/man/ja/man1/sl.1`, where `man -L ja` finds it (as Fedora
##   installs it), rather than as `man1/sl.1.ja`. The rule is appended only
##   when the Makefile does not have it yet, so reconfiguring the same
##   extracted tree does not add it twice.
##
## Prior art: Nixpkgs `pkgs/by-name/sl/sl/package.nix` (eyJhb 5.05,
## `buildInputs = [ ncurses ]`) and Spack
## `repos/spack_repo/builtin/packages/sl/package.py` (5.02,
## `depends_on("ncurses")`). Neither exposes a build option.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SlVersion* = "5.02"
  SlTag* = SlVersion
  SlRepository* = "https://github.com/mtoyoda/sl"
  SlSourceUrl* =
    "https://deb.debian.org/debian/pool/main/s/sl/sl_" & SlVersion &
      ".orig.tar.gz"
  SlSourceSha256* =
    "1e5996757f879c81f202a18ad8e982195cf51c41727d3fea4af01fdcbbb5563a"
  ## Link against the catalog's wide ncurses and its terminfo library.
  SlLinkPatch* =
    "sed -i 's/ -lncurses$/ -lncursesw -ltinfow/' ./src/Makefile"
  ## The install rule upstream's Makefile lacks, added once.
  SlInstallRulePatch* =
    "grep -q '^repro_install:' ./src/Makefile || " &
      "printf '\\nrepro_install: sl\\n" &
      "\\tinstall -Dm755 sl $(DESTDIR)/usr/bin/sl\\n" &
      "\\tinstall -Dm644 sl.1 $(DESTDIR)/usr/share/man/man1/sl.1\\n" &
      "\\tinstall -Dm644 sl.1.ja $(DESTDIR)/usr/share/man/ja/man1/sl.1\\n'" &
      " >> ./src/Makefile"
  SlNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "grep",
    "install-file",
  ]

package slSource:
  versions:
    "5.02":
      sourceRevision = SlTag
      sourceUrl = SlSourceUrl
      sourceRepository = SlRepository

  fetch:
    url: SlSourceUrl
    sha256: SlSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## Rewrites the Makefile's link line.
    "sed"
    ## Checks whether the install rule is already there.
    "grep"
    ## `install`, used by the added install rule.
    "install-file"

  buildDeps:
    ## `libncursesw`, `libtinfow` and `curses.h`.
    "ncurses"

  config:
    discard

  executable sl:
    discard

  build:
    setCurrentOwningPackageOverride("slSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @[SlLinkPatch, SlInstallRulePatch])
      discard pkg.executable("sl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses"

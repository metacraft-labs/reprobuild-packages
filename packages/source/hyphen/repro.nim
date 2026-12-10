## ``hyphen`` -- Hyphen 2.8.10, the hyphenation library (``libhyphen``)
## that LibreOffice, Scribus and other text layout code use with
## TeX-derived ``hyph_*.dic`` pattern files, built from the upstream release
## tarball.
##
## The tarball's ``configure`` and ``hyph_en_US.dic`` are pre-generated, so
## the build needs only a C compiler: the perl rule that regenerates the
## en_US patterns does not run (2.8.10's NEWS says so; the generated file
## is newer than its inputs). 2.8.10 adds ``hyphen.pc``. Installed:
## ``libhyphen.so.0``, ``hyphen.h``, ``hyphen.pc`` and ``bin/substrings.pl``
## (the pattern-preparation script for dictionary authors; it runs under
## perl, which is not a runtime dependency of the library).
##
## Digest: the SHA-256 of the bytes downloaded from dev-www.libreoffice.org
## when this recipe was written (2026-12-10); it equals
## ``HYPHEN_SHA256SUM`` in LibreOffice core's published ``download.lst``,
## and the GitHub release asset has the same bytes.
##
## Licence: GPL-2.0-or-later, LGPL-2.1-or-later or MPL-1.1 (tri-licence);
## the en_US patterns are under their own permissive notice.
##
## Build verification: built in the cloud sandbox (V2) only if the commit
## that adds this recipe says so; otherwise not built.
##
## Prior art mirrored: Nixpkgs ``pkgs/by-name/hy/hyphen`` (no patches, no
## configure flags) and Spack ``hyphen/package.py`` (no variants). Nixpkgs
## installs only the library, scripts and headers, leaving the en_US
## patterns to its separate hyphenation-dictionary packages; this recipe
## does the same by default, because ``hunspell-dictionaries`` installs the
## LibreOffice patterns (en_US included) into the same ``share/hyphen``.
## Option ``enUsPatterns`` (default off) keeps upstream's own copy.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HyphenVersion* = "2.8.10"
  HyphenSourceUrl* =
    "https://dev-www.libreoffice.org/src/hyphen-" & HyphenVersion & ".tar.gz"
  HyphenSourceHash* =
    "a51c876e588108695e88450310d9b3ea9d94d30bcd455c9a2bad2ffed09c1160"
  HyphenSourceRepository* = "https://github.com/hunspell/hyphen"
  HyphenConfigureOptions* = [
    "--disable-static",
  ]
  HyphenDropEnUsPatterns* =
    "rm -rf \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/hyphen\""
  HyphenNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
  ]

proc hyphenPostInstall*(enUsPatterns: bool): seq[string] =
  ## Drops upstream's en_US pattern file unless it is asked for.
  if not enUsPatterns:
    result.add(HyphenDropEnUsPatterns)

package hyphenSource:
  versions:
    "2.8.10":
      sourceRevision = "v" & HyphenVersion
      sourceUrl = HyphenSourceUrl
      sourceRepository = HyphenSourceRepository

  fetch:
    url: HyphenSourceUrl
    sha256: HyphenSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## What the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"

  buildDeps:
    discard

  config:
    ## Also install upstream's `share/hyphen/hyph_en_US.dic`.
    enUsPatterns: bool = false

  library libHyphen:
    ## `libhyphen.so.0`, `hyphen.h` and `hyphen.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("hyphenSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @HyphenConfigureOptions,
        postInstallCommands = hyphenPostInstall(
          readConfigurable[bool]("package.hyphenSource.enUsPatterns")))
      discard pkg.library("libHyphen")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

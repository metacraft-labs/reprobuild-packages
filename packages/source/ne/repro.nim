## ne, the nice editor, built from its upstream tagged source.
##
## ne is a modeless terminal editor with menus, a command line and
## recordable macros, sparing in resources.
##
## ## Source and digest
##
## Release 3.3.4. Upstream publishes tags but no release assets (its old
## download site now redirects to the GitHub repository), so the fetch pins
## the GitHub tag archive. Its SHA-256 is the one Debian records for the
## unmodified `ne_3.3.4.orig.tar.gz` in `ne_3.3.4-3.dsc`; the same digest was
## computed over that file downloaded on 2026-12-10, and `git archive` of
## the tag reproduces it byte for byte.
##
## ## Build
##
## No configure step. Upstream's top-level `makefile` builds with its
## default target, `build`: the documentation (`doc/`, through `makeinfo`)
## and then the editor (`src/`). The editor cannot be built without
## `makeinfo` and `perl` either way: its command tables (`names.c`,
## `enums.h`, `hash.c`, `help.c`, ...) are generated from `ne.texinfo` by
## `makeinfo -D autohelp` and `info2src.pl`, and `version.pl` writes
## `version.h`. TeX is not needed; the PDF manual is not built.
##
## * `version.pl` is run as `perl version.pl` (Nixpkgs does the same), and
##   stamps its date from `SOURCE_DATE_EPOCH`, Debian's reproducible-build
##   patch, set to the 3.3.4 tag's commit time, so the version string
##   (`ne --help` prints it) does not depend on the day of the build.
## * `CC=gcc`: the makefile adds its `-std=c99` and warning flags only when
##   the compiler names itself gcc, and under GCC 15's C23 default the
##   old-style declarations in its termcap headers need `-std=c99`.
## * `LIBS=-ltinfow`: ne uses only terminfo calls (setupterm, tparm,
##   tputs); Debian links `-ltinfo` the same way. `-lm` is appended by the
##   makefile.
## * `STRIP=true` leaves stripping to the install mirror, as Debian does.
##
## Install puts `usr/bin/ne`, its syntax and macro files under
## `usr/share/ne` (the compiled-in global directory), the man page, the
## info manual and the HTML and text manuals under `usr/share/doc/ne`.
##
## Prior art: Nixpkgs (`pkgs/by-name/ne/ne`) builds the same tag with
## ncurses, perl and texinfo (plus TeX and ghostscript, which only the PDF
## needs) and `-lncurses`; Spack has no package. Neither exposes build
## options, so this recipe has none.
##
## Built: not built. The cloud sandbox could not provision its ncurses
## build dependency, so the first build of this recipe is the fleet's.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NeVersion* = "3.3.4"
  NeSourceRepository* = "https://github.com/vigna/ne"
  NeSourceUrl* =
    NeSourceRepository & "/archive/refs/tags/" & NeVersion & ".tar.gz"
  NeSourceHash* =
    "6958b5cd051d85dcdebbf45aeed2af077346a58d1d18ad14e1db477ce5519d29"
  NeSourceDateEpoch* = "1738860744"
    ## The commit time of tag 3.3.4 (2025-02-06 16:52:24 UTC).
  NeMakeVars* = [
    "PREFIX=/usr",
    "CC=gcc",
    "LIBS=-ltinfow",
    "STRIP=true",
  ]
  NeSrcPatches* = [
    "sed -i 's|\\./version\\.pl |perl version.pl |' src/makefile",
    "sed -i 's/localtime(time())/gmtime($ENV{SOURCE_DATE_EPOCH} || time)/g' " &
      "src/version.pl",
  ]
  NeNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "perl",
    "texinfo",
    "sed",
    "gzip",
    "uname",
  ]
  NeBuildDeps* = [
    "ncurses >=6.0",
  ]

package neSource:
  versions:
    "3.3.4":
      sourceRevision = NeVersion
      sourceUrl = NeSourceUrl
      sourceRepository = NeSourceRepository

  fetch:
    url: NeSourceUrl
    sha256: NeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `version.pl` and `info2src.pl`.
    "perl"
    ## `makeinfo`: the generated command tables and the manuals.
    "texinfo"
    ## The doc makefile post-processes the manuals with sed and gzips the
    ## info file.
    "sed"
    "gzip"
    ## The top-level makefile reads the OS name with `uname -s`.
    "uname"

  buildDeps:
    ## libtinfow: setupterm, tparm, tputs.
    "ncurses >=6.0"

  config:
    discard

  executable ne:
    ## `usr/bin/ne` and its data under `usr/share/ne`.
    discard

  build:
    setCurrentOwningPackageOverride("neSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @NeMakeVars,
        skipConfigure = true,
        srcPatches = @NeSrcPatches,
        extraEnv = @[("SOURCE_DATE_EPOCH", NeSourceDateEpoch)],
        configureOutputFiles = @["makefile"])
      discard pkg.executable("ne")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"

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
## * `doc/makefile` compresses the info manual with `gzip -9`, which
##   records the file's name and modification time; the recipe adds `-n`
##   so `ne.info.gz` does not change from build to build.
## * Each `sed` patch is followed by a `grep` for its result, so a patch
##   that stops matching a future source fails the configure step instead
##   of being skipped silently.
## * The archive ships `src/version.texinfo` as a symlink to
##   `../doc/version.texinfo`, a file `version.pl` writes during the build.
##   The dangling link would stop the copy into the build tree (`cp -aL`),
##   so it is removed first; `src/makefile` recreates it
##   (`version.texinfo: ../doc/version.texinfo`).
## * The top-level `build` target runs
##   `( cd src; $(MAKE) clean; $(MAKE) ...; $(STRIP) ne )`, so the
##   subshell's status is that of the last command (`true` here) and a
##   failed compile is reported as success. The recipe chains it with `&&`
##   so a compile failure fails the build step.
## * Serial make: `src/makefile` is not parallel-safe. `ansi.o`,
##   `syn_utf8.o` and `syn_utils.o` do not depend on the generated
##   `enums.h`, and the multi-target rule that generates `enums.h`,
##   `names.c`, ... runs once per target in parallel. Debian builds ne with
##   `--no-parallel`; Nixpkgs does not enable parallel building.
##   `makeJobs = 1` sets `MAKEFLAGS=-j1`, but the engine appends the `-j`
##   width RunQuota grants to the make command line, and that wins (a
##   `repro build` with this recipe still compiled in parallel). So the
##   recipe also appends `.NOTPARALLEL:` to `src/makefile`, which GNU make
##   honours at any `-j`.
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
## Built: not with `repro build`. On 2026-12-11 and 2026-12-12 native
## builds on x86_64 Linux (GCC 15.3, GNU make 4.4.1, texinfo 7.2, Nixpkgs
## ncurses 6.6 with `libtinfow` linked to its `libncursesw`) repeated this
## recipe's steps: the patches above, the copy into `build/`, make with
## these make variables, and the install. With `MAKEFLAGS=-j1` and `-j8` on
## the make command line, as the engine runs it, the build installed
## `usr/bin/ne` 3 times out of 3, and `ne --help` reports
## `ne, the nice editor 3.3.4 (2025-02-06)`. Without the `.NOTPARALLEL`
## patch the same build failed 2 times out of 2, and without the link
## removal the copy step failed. A `repro build` on 2026-12-12 with Nix
## provisioning (`--tool-provisioning=nix`, before the `.NOTPARALLEL`
## patch) copied the tree and failed its build step on the missing
## `curses.h` of the Nix ncurses realization. It also compiled in parallel,
## which is how the `-j` override was found. No `repro build` of this
## recipe has succeeded yet, for ncurses reasons: path provisioning has no
## realization of the ncurses library, the Nix one lacks the headers and
## `libtinfow`, and the catalog's ncurses recipe failed to build its C++
## binding with GCC 15.3.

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
  NeVersionTexinfoLink* = "src/src/version.texinfo"
    ## Shipped as a symlink to `../doc/version.texinfo`, which only
    ## `version.pl` creates, so it dangles in the extracted tree.
  NeLoudBuildPatch* =
    "sed -i '/^build:/,/^$/s/; / \\&\\& /g' src/makefile"
    ## Chains the top-level `build` recipe's subshell with `&&`.
  NeSerialMakefilePatch* =
    "grep -qx '.NOTPARALLEL:' src/src/makefile || " &
      "printf '\\n.NOTPARALLEL:\\n' >> src/src/makefile"
    ## GNU make runs a makefile that names `.NOTPARALLEL` serially at any
    ## `-j`, including the width the engine appends to the command line.
  NeReproducibleInfoPatch* =
    "sed -i 's/gzip -9 /gzip -9n /' src/doc/makefile"
    ## `gzip -n` leaves the name and time stamp out of `ne.info.gz`.
  NePatchChecks* = [
    "grep -q 'perl version\\.pl ' src/makefile",
    "grep -q 'SOURCE_DATE_EPOCH' src/version.pl",
    "grep -qF '( cd src && ' src/makefile",
    "grep -q 'gzip -9n ' src/doc/makefile",
  ]
    ## One check per `sed` patch in `NeSrcPatches`, placed right after it:
    ## `set -e` then stops the configure step when a patch no longer
    ## matches the source.
  NeSrcPatches* = [
    "sed -i 's|\\./version\\.pl |perl version.pl |' src/makefile",
    NePatchChecks[0],
    "sed -i 's/localtime(time())/gmtime($ENV{SOURCE_DATE_EPOCH} || time)/g' " &
      "src/version.pl",
    NePatchChecks[1],
    NeLoudBuildPatch,
    NePatchChecks[2],
    NeReproducibleInfoPatch,
    NePatchChecks[3],
    NeSerialMakefilePatch,
    "rm -f " & NeVersionTexinfoLink,
  ]
  NeMakeJobs* = 1
    ## `src/makefile` is not parallel-safe; see the header.
  NeNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "perl",
    "texinfo",
    "sed",
    "grep",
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
    ## The patch checks and the `.NOTPARALLEL` guard.
    "grep"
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
        makeJobs = NeMakeJobs,
        configureOutputFiles = @["makefile"])
      discard pkg.executable("ne")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"

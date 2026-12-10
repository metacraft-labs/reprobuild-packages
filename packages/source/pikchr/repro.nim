## `pikchr` from source: one C file, compiled with `-DPIKCHR_SHELL`.
##
## Realizes `packages/interfaces/pikchr`. Pikchr is a single C translation
## unit; defining `PIKCHR_SHELL` adds the `main()` of the command-line tool,
## and it needs nothing beyond libc and libm.
##
## ## What the version pins
##
## 1.0.0, upstream's one tagged release (tags `release` and
## `version-1.0.0`, check-in `1adc7177fb04…`, 2024-04-01). It is also the
## last kind of check-in that ships `pikchr.c` ready-made: since 2025-03-05
## trunk generates the file with `lemon` and `mkversion`, which is the build
## nixpkgs follows. The 1.0.0 command has no `--version` option (trunk added
## one after the release).
##
## ## Where the digest comes from
##
## Upstream publishes no checksum for its tarballs, which the Fossil server
## generates on request. The SHA-256 below is over bytes downloaded from
## pikchr.org (the same bytes in three downloads on 2026-12-10). What makes
## the contents upstream's is Fossil's content addressing: the tarball's
## `manifest` hashes (SHA3-256) to the check-in id in the URL, and every
## file in the tarball hashes to the artifact id that manifest lists for it
## -- `pikchr.c` to `9aac00a46506e993…`. If a server upgrade ever changes the
## tarball's bytes, its contents can be checked the same way before the
## digest is renewed.
##
## ## The build
##
## Upstream's `Makefile` builds `pikchr` from `pikchr.c`, but `pikchr.c` is
## itself a target there (`lemon pikchr.y`), and building `lemon` first makes
## it newer than the shipped file, so `make pikchr` would regenerate
## `pikchr.c` and `pikchr.h`. The recipe instead compiles the shipped file
## with upstream's own command line, through two targets appended to the
## `Makefile`: `repro_cli` (made the default goal) and `repro_install`.
##
## `CFLAGS` deviates from the `Makefile`'s developer default, `-O0 -g -Wall
## -Wextra`, which nixpkgs does not override: `-g` would write the build
## directory into the executable, so the recipe passes `-O2 -Wall -Wextra`.
## nixpkgs' one option, `enableTcl` (default on), also builds the `piktcl`
## Tcl extension; this catalog has no Tcl package, and upstream's rule for it
## hard-codes `/usr/include/tcl8.6` and `-ltcl8.6`, so the recipe offers no
## such option. nixpkgs also installs `pikchr.h` and a `pikchr.o` for
## embedding the renderer in another program; the package this recipe
## realizes is the command, so it installs that alone. Spack has no pikchr
## package.
##
## Built in the cloud sandbox (V2): `repro build packages/source/pikchr
## --tool-provisioning=path` with GNU make 4.4.1 and gcc 15.2.0, and the
## built `pikchr --svg-only` rendered a fixture to an SVG document.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PikchrVersion* = "1.0.0"
  PikchrCheckin* =
    "1adc7177fb048810e6bb5a5a68127f7b2d889acb0d1fd0b456f5c4f3381941d9"
  PikchrTarballUrl* = "https://pikchr.org/home/tarball/" & PikchrCheckin &
    "/pikchr-" & PikchrVersion & ".tar.gz"
  PikchrTarballSha256* =
    "ec36aa8bb29e699d350f19aa2077014484818d09cce533c2890624a9cf73e60f"
  PikchrSourceArtifact* =
    "9aac00a46506e993db45b740f7a7957f8f381b37001e196199dfc25642c44f06"
    ## The SHA3-256 of `pikchr.c` at the check-in, as its manifest lists it.

  PikchrMakefileTargets* =
    "\n.PHONY: repro_cli repro_install\n" &
    "repro_cli:\n" &
    "\t$(CC) $(CFLAGS) -DPIKCHR_SHELL pikchr.c -o pikchr $(LIBS)\n" &
    "\nrepro_install:\n" &
    "\tmkdir -p $(DESTDIR)/usr/bin\n" &
    "\tcp -f pikchr $(DESTDIR)/usr/bin/pikchr\n"
    ## Appended to upstream's `Makefile`. Neither target names `pikchr.c` as
    ## a prerequisite, so the `lemon` rule never runs.

package pikchrSource:
  versions:
    "1.0.0":
      sourceRevision = "version-1.0.0"
      sourceUrl = PikchrTarballUrl
      sourceRepository = "https://pikchr.org/home"

  fetch:
    url: PikchrTarballUrl
    sha256: PikchrTarballSha256
    # The tarball wraps its tree in `pikchr-1.0.0/`.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"

  config:
    discard

  executable pikchr:
    discard

  build:
    setCurrentOwningPackageOverride("pikchrSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @[
          ".DEFAULT_GOAL=repro_cli",
          "CFLAGS=-O2 -Wall -Wextra",
        ],
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @[
          "printf '" & PikchrMakefileTargets & "' >> ./src/Makefile",
        ],
      )
      discard pkg.executable("pikchr")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

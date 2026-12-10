## `mandoc` from source: the BSD formatter for mdoc(7) and man(7) pages.
##
## Built in the cloud sandbox (V2): a path-mode build against the zlib source
## recipe produced a `mandoc` that rendered an mdoc page with `-Tutf8`, read a
## gzip-compressed page, and found nothing to report with `-Tlint`.
##
## ## What the version pins
##
## 1.14.6 (2021-09-23), the latest release upstream has cut. The tarball's
## SHA-256 is the one upstream publishes beside it, at
## `https://mandoc.bsd.lv/snapshots/mandoc-1.14.6.sha256`; nixpkgs pins the
## same value. Upstream keeps its history in CVS and publishes release
## snapshots, so the revision below names the snapshot.
##
## ## Build shape
##
## mandoc's `configure` is hand-written. It takes no arguments, reads its
## settings from a sourced `configure.local` in the current directory, and
## writes `config.h` and `Makefile.local` there. The recipe therefore writes
## `configure.local` into the extracted tree, runs `configure` there, and
## lets `skipConfigure` copy the configured tree into the build directory,
## the way `packages/source/iproute2` drives its hand-written script.
##
## `configure.local` follows nixpkgs' `pkgs/by-name/ma/mandoc/package.nix`:
##
##   * `HAVE_WCHAR=1` and `UTF8_LOCALE=C.UTF-8` replace the `locale -a`
##     probe, so `-Tutf8` output does not depend on the locales the build
##     host has installed.
##   * `LN="ln -sf"` installs the `man`, `apropos`, `whatis` and
##     `makewhatis` names as symlinks to `mandoc` rather than hard links.
##   * `CC` and `AR` name the declared toolchain.
##
## Where it departs from nixpkgs, Reprobuild's conventions decide:
##
##   * `PREFIX=/usr` and `MANDIR=/usr/share/man` instead of a store path;
##     `SBINDIR` keeps upstream's `/usr/sbin`.
##   * `OSENUM=MANDOC_OS_OTHER`, the value `uname` selects on Linux, set so
##     the result does not depend on the build host.
##   * `BINM_PAGER=less` and `HAVE_LESS_T=1` replace the probe that runs the
##     build host's `less`; `less` is what upstream selects whenever it is
##     present, and the catalog's `less` supports `-T`.
##   * `CFLAGS` is upstream's default warning set with `-O2` in place of
##     `-g`: debug information records the build directory.
##   * `OSNAME` stays unset (nixpkgs sets `Nixpkgs`), so a page that leaves
##     `.Os` empty shows the running system's `uname -sr`, as upstream
##     intends.
##
## nixpkgs' check phase (`make regress`) needs perl and is not run here.
##
## ## What it publishes
##
## `make install` installs the whole suite. The recipe publishes `mandoc`
## and `demandoc`. It does not publish the `man`, `apropos`, `whatis`,
## `makewhatis` and `soelim` names, which `man-db` and `groff` provide in
## the catalog.
##
## ## Dependencies
##
## zlib, for reading gzip-compressed pages. `configure` links `-lz`
## unconditionally and includes `<zlib.h>` without probing; the engine's
## `CPATH` and `LIBRARY_PATH` for declared dependencies are enough.
## `coreutils` supplies `install`, `ln`, `mkdir`, `mv`, `cat`, `dirname`
## and `rm`; `binutils` supplies `ar`.
##
## Spack has no mandoc package, so there is no variant to mirror, and
## nixpkgs exposes no override arguments.

import std/[os, strutils]

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MandocVersion* = "1.14.6"
  MandocSourceUrl* = "https://mandoc.bsd.lv/snapshots/mandoc-" &
    MandocVersion & ".tar.gz"
  MandocSourceSha256* =
    "8bf0d570f01e70a6e124884088870cbed7537f36328d512909eb10cd53179d9c"
  MandocSourceRepository* = "https://cvsweb.bsd.lv/mandoc/"
  MandocNativeBuildDeps* = ["make", "gcc >=11", "binutils >=2.39",
                            "coreutils"]
  MandocBuildDeps* = ["zlib"]
  ## The settings `configure` reads from `configure.local`, one shell
  ## assignment per line.
  MandocConfigureLocal* = [
    "PREFIX=/usr",
    "MANDIR=/usr/share/man",
    "CC=gcc",
    "AR=ar",
    "CFLAGS=\"-O2 -W -Wall -Wmissing-prototypes -Wstrict-prototypes " &
      "-Wwrite-strings -Wno-unused-parameter\"",
    "LN=\"ln -sf\"",
    "OSENUM=MANDOC_OS_OTHER",
    "HAVE_WCHAR=1",
    "UTF8_LOCALE=C.UTF-8",
    "BINM_PAGER=less",
    "HAVE_LESS_T=1",
  ]

proc mandocSourcePatches*(): seq[string] =
  ## Writes `configure.local` into the extracted tree and runs `configure`
  ## there, before `skipConfigure` copies the tree into the build directory.
  var printfArgs: seq[string]
  for line in MandocConfigureLocal:
    printfArgs.add(quoteShell(line))
  @[
    "printf '%s\\n' " & printfArgs.join(" ") & " > src/configure.local",
    "(cd src && ./configure)",
  ]

package mandocSource:
  versions:
    "1.14.6":
      sourceRevision = MandocVersion
      sourceUrl = MandocSourceUrl
      sourceRepository = MandocSourceRepository

  fetch:
    url: MandocSourceUrl
    sha256: MandocSourceSha256
    # The snapshot wraps its tree in one `mandoc-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # `ar` builds the internal `libmandoc.a`.
    "binutils >=2.39"
    "coreutils"

  buildDeps:
    "zlib"

  config:
    discard

  executable mandoc:
    discard

  executable demandoc:
    discard

  build:
    setCurrentOwningPackageOverride("mandocSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
                                  prefixFlagFormat = "",
                                  skipConfigure = true,
                                  srcPatches = mandocSourcePatches())
      discard pkg.executable("mandoc")
      discard pkg.executable("demandoc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib"

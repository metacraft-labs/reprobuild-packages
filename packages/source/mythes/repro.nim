## ``mythes`` -- MyThes 1.2.7, the thesaurus library (``libmythes-1.2``)
## that reads OpenOffice/LibreOffice ``th_*.dat`` thesauri through their
## ``.idx`` index, built from the upstream release tarball.
##
## Installed: ``libmythes-1.2.so.0``, ``mythes.hxx``, ``mythes.pc`` and
## ``bin/th_gen_idx.pl``, the perl script that writes a thesaurus's
## ``.idx`` from its ``.dat`` (``hunspell-dictionaries`` runs it at build
## time; the library itself does not need perl).
##
## Upstream's ``configure`` asks pkg-config for hunspell unconditionally,
## but only the ``example`` program, which ``make check`` builds and nothing
## installs, uses it: the library does not include or link hunspell. This
## recipe therefore sets the documented ``HUNSPELL_CFLAGS``/``HUNSPELL_LIBS``
## overrides, which make that check pass without pkg-config, instead of
## declaring hunspell (Nixpkgs puts hunspell in ``buildInputs`` for the same
## check). ``--disable-werror``: 1.2.7 builds with ``-Werror`` unless told
## otherwise, which ties a release build to one compiler's warning set.
##
## Digest: the SHA-256 of the bytes downloaded from dev-www.libreoffice.org
## when this recipe was written (2026-12-10); it equals
## ``MYTHES_SHA256SUM`` in LibreOffice core's published ``download.lst``,
## and the GitHub release asset has the same bytes.
##
## Licence: BSD-3-Clause (Kevin Hendricks); the bundled sample data is under
## the WordNet licence and is not installed.
##
## Build verification: built in the cloud sandbox (V2) only if the commit
## that adds this recipe says so; otherwise not built.
##
## Prior art: Nixpkgs ``pkgs/by-name/my/mythes`` (1.2.4, no patches, no
## flags, no options). Spack has no mythes package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MythesVersion* = "1.2.7"
  MythesSourceUrl* =
    "https://dev-www.libreoffice.org/src/mythes-" & MythesVersion & ".tar.xz"
  MythesSourceHash* =
    "861af73ad57ee240647a79a64e31f214de6d63ea53e406d2d4c1f730706dd921"
  MythesSourceRepository* = "https://github.com/hunspell/mythes"
  MythesConfigureOptions* = [
    "--disable-static",
    "--disable-werror",
    # pkg-config's documented per-module overrides: the library does not
    # use hunspell, only the uninstalled `example` check program does.
    "HUNSPELL_CFLAGS=-DMYTHES_WITHOUT_HUNSPELL",
    "HUNSPELL_LIBS=-lc",
  ]
  MythesNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
  ]

package mythesSource:
  versions:
    "1.2.7":
      sourceRevision = "v" & MythesVersion
      sourceUrl = MythesSourceUrl
      sourceRepository = MythesSourceRepository

  fetch:
    url: MythesSourceUrl
    sha256: MythesSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## What the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    "make"
    ## A C++ compiler: the library is C++.
    "gcc >=11"

  buildDeps:
    discard

  config:
    discard

  library libMythes:
    ## `libmythes-1.2.so.0`, `mythes.hxx` and `mythes.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("mythesSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MythesConfigureOptions)
      discard pkg.libraryAlias("libMythes", "libmythes-1.2")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

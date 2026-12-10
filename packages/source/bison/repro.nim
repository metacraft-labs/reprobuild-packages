## Source-from-tarball GNU Bison recipe.
##
## GNU Bison is the LALR(1)/GLR parser generator and the catalog's ``yacc``.
## gcc, clingo, gobject-introspection and ksolid generate parsers with it
## at build time. This recipe realizes the ``bison`` interface owned by
## reprobuild's standard library (which also offers it through Nix and
## Scoop); it does not redefine that interface.
##
## ## Source and digest
##
## GNU Bison 3.8.2, the latest stable release on ftp.gnu.org. The SHA-256
## below was computed over bytes downloaded from ftp.gnu.org, after the
## detached upstream signature (``bison-3.8.2.tar.xz.sig``) verified against
## the GNU keyring. Nixpkgs and Spack pin the ``.tar.gz`` archive of the same
## release, so their digests differ from this ``.tar.xz`` one.
##
## Build status: not built.
##
## ## Build shape and options
##
## Plain autotools: the release tarball ships a generated ``configure`` and
## bison's own generated parser, so building it needs no bison. The build
## tools follow Nixpkgs (``pkgs/by-name/bi/bison``: m4 and perl native, m4
## propagated) and Spack (``bison/package.py``: m4 for build and run):
##
##   * ``M4=m4`` records a bare ``m4`` as the macro processor bison runs, so
##     the installed bison finds m4 on ``PATH`` (or through ``$M4``) instead
##     of the build sandbox's m4 path, which does not exist afterwards.
##   * ``--enable-relocatable`` makes bison find its skeletons relative to
##     its own executable, so the install tree works wherever it is mirrored.
##     Nixpkgs and Spack install into a fixed prefix and do not need it.
##   * ``yacc`` (Spack ``provides("yacc")``; upstream ``--disable-yacc``)
##     installs the ``yacc`` wrapper and ``liby``. On by default, as in both.
##   * Spack's ``+color`` variant (off by default) needs GNU libtextstyle,
##     which this catalog does not package, so it is not offered.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BisonVersion* = "3.8.2"
  BisonUrl* = "https://ftp.gnu.org/gnu/bison/bison-3.8.2.tar.xz"
  BisonSha256* =
    "9bba0214ccf7f1079c5d59210045227bcf619519840ebfa80cd3849cff5a5bf2"
  BisonYaccConfigKey* = "package.bisonSource.yacc"
    ## The key of the ``yacc`` configurable in the ``config:`` block.

func bisonConfigureOptions*(withYacc: bool = true): seq[string] =
  ## The ``./configure`` flags, rendered from the configurables so the
  ## build and the contract test cannot disagree.
  result = @["M4=m4", "--enable-relocatable"]
  if not withYacc:
    result.add("--disable-yacc")

proc bisonYaccRequested*(): bool =
  ## The ``yacc`` configurable, read through the key-only reader.
  readConfigurable[bool](BisonYaccConfigKey)

package bisonSource:
  versions:
    "3.8.2":
      sourceRevision = "v3.8.2"
      sourceUrl = "https://ftp.gnu.org/gnu/bison/bison-3.8.2.tar.xz"
      sourceRepository = "https://git.savannah.gnu.org/git/bison.git"

  fetch:
    url: "https://ftp.gnu.org/gnu/bison/bison-3.8.2.tar.xz"
    sha256: "9bba0214ccf7f1079c5d59210045227bcf619519840ebfa80cd3849cff5a5bf2"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure checks for a GNU m4 that supports frozen files.
    "m4"
    ## perl drives the build's documentation and example generators.
    "perl >=5.32"

  config:
    ## Install the ``yacc`` wrapper and ``liby`` (upstream default).
    yacc: bool = true

  executable bison:
    ## ``bin/bison``, the parser generator.
    discard

  build:
    setCurrentOwningPackageOverride("bisonSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = bisonConfigureOptions(bisonYaccRequested()))
      discard pkg.executable("bison")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## bison pipes its skeletons through m4 on every run.
    "m4"

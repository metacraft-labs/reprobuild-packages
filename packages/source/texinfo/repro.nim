## GNU Texinfo built from its upstream 7.3 release.
##
## Texinfo is the GNU documentation system: `makeinfo` (an alias of
## `texi2any`) turns `.texi` sources into Info, HTML, DocBook and plain
## text; `install-info` maintains an Info directory file; `info` is the
## stand-alone Info reader; `texindex`, `texi2dvi` and `texi2pdf` serve
## the TeX output path. GNU packages need `makeinfo` whenever they rebuild
## a manual, and `install-info` when they install one.
##
## The converters are Perl programs, so Perl is needed both to build and
## to run them. The `info` reader is C and links a termcap library: the
## recipe provides ncurses, so the reader is always built rather than
## silently skipped when configure finds no termcap library. Messages are
## translated through the C library's gettext.
##
## Source: the ftp.gnu.org release tarball. GNU publishes a detached
## signature and no checksum (the 7.3 announcement lists URLs only), so
## the SHA-256 below was computed from the bytes downloaded for this
## recipe; the signature verified against the GNU keyring, and the digest
## equals the one nixpkgs records for the same `.tar.xz`.
##
## Prior art: nixpkgs `pkgs/development/tools/misc/texinfo/common.nix`
## (7.3, `PERL=` the build Perl, XS left to configure on native builds,
## ncurses and the `info` reader only in `texinfoInteractive`) and Spack's
## `texinfo/package.py` (7.3 as `.tar.gz`, depends on perl, ncurses and
## gettext, variant `xs` default off, giving `--disable-perl-xs`). This
## recipe follows Spack: ncurses always, and the `perlXs` option below,
## off by default, selects upstream's optional C (XS) extension modules.
## They speed up `texi2any` but tie the installed modules to the Perl
## they were built against.
##
## Status: not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TexinfoVersion* = "7.3"
  TexinfoSourceUrl* =
    "https://ftp.gnu.org/gnu/texinfo/texinfo-" & TexinfoVersion & ".tar.xz"
  TexinfoSourceHash* =
    "51f74eb0f51cfa9873b85264dfdd5d46e8957ec95b88f0fb762f63d9e164c72e"
  TexinfoSourceRepository* = "https://git.savannah.gnu.org/git/texinfo.git"
  TexinfoExecutables* = [
    "makeinfo",
    "texi2any",
    "installInfo",
    "info",
    "texindex",
  ]
  TexinfoNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "perl >=5.8",
  ]
  TexinfoBuildDeps* = [
    "ncurses",
  ]
  TexinfoRuntimeDeps* = [
    "perl >=5.8",
    "ncurses",
    "awk",
  ]

proc texinfoConfigureOptions*(perlXs = false): seq[string] =
  ## Spack's `xs` variant: `--enable-perl-xs` builds the XS modules,
  ## `--disable-perl-xs` keeps `texi2any` pure Perl.
  @[if perlXs: "--enable-perl-xs" else: "--disable-perl-xs"]

package texinfoSource:
  versions:
    "7.3":
      sourceRevision = "texinfo-" & TexinfoVersion
      sourceUrl = TexinfoSourceUrl
      sourceRepository = TexinfoSourceRepository

  fetch:
    url: TexinfoSourceUrl
    sha256: TexinfoSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## The `info` reader, `install-info` and, with XS, the Perl
    ## extension modules are C.
    "gcc >=11"
    ## configure records this Perl as the converters' interpreter, and
    ## the build runs it to generate parts of the manuals and modules.
    "perl >=5.8"

  buildDeps:
    ## The termcap library the `info` reader links.
    "ncurses"

  config:
    ## Build upstream's optional XS (C) Perl modules (Spack: `+xs`).
    perlXs: bool = false

  executable makeinfo:
    ## `bin/makeinfo`, the traditional name of `texi2any`.
    discard
  executable texi2any:
    discard
  executable installInfo:
    ## `bin/install-info`.
    discard
  executable info:
    ## `bin/info`, the stand-alone reader.
    discard
  executable texindex:
    discard

  build:
    setCurrentOwningPackageOverride("texinfoSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = texinfoConfigureOptions(
          readConfigurable[bool]("package.texinfoSource.perlXs")))
      for name in TexinfoExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "perl >=5.8"
    "ncurses"
    ## `texindex` is an awk program.
    "awk"

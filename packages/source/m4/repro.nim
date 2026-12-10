## Source-from-tarball GNU m4 recipe.
##
## GNU m4 is the macro processor behind autoconf, bison and flex: autoconf
## expands every ``configure.ac`` through it, and bison and flex pipe their
## skeletons through it on every run. This recipe realizes the ``m4``
## interface owned by reprobuild's standard library (which also offers it
## through Nix and Scoop); it does not redefine that interface.
##
## ## Source and digest
##
## GNU m4 1.4.21, the latest stable release on ftp.gnu.org. The SHA-256 below
## was computed over bytes downloaded from ftp.gnu.org, after the detached
## upstream signature (``m4-1.4.21.tar.xz.sig``) verified against the GNU
## keyring. Nixpkgs and Spack pin the ``.tar.bz2`` and ``.tar.gz`` archives
## of the same release, so their digests differ from this ``.tar.xz`` one.
##
## Build status: not built.
##
## ## Build shape and options
##
## Plain autotools: the release tarball ships a generated ``configure``, so
## no bootstrap tools are needed. The flags follow Nixpkgs
## (``pkgs/by-name/gn/gnum4``) and Spack (``m4/package.py``):
##
##   * ``syscmdShell`` (Nixpkgs ``--with-syscmd-shell``) names the shell the
##     ``syscmd`` and ``esyscmd`` builtins run. The default stays upstream's
##     ``/bin/sh``; Nixpkgs points it at its own store shell, which has no
##     counterpart here.
##   * ``--without-libsigsegv``: Spack's ``+sigsegv`` variant links GNU
##     libsigsegv, which this catalog does not package. m4 1.4.21 handles
##     stack overflow through gnulib's ``c-stack`` without it; the flag keeps
##     configure from picking up a libsigsegv that merely happens to be on
##     the build host.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  M4Version* = "1.4.21"
  M4Url* = "https://ftp.gnu.org/gnu/m4/m4-1.4.21.tar.xz"
  M4Sha256* =
    "f25c6ab51548a73a75558742fb031e0625d6485fe5f9155949d6486a2408ab66"
  M4SyscmdShellConfigKey* = "package.m4Source.syscmdShell"
    ## The key of the ``syscmdShell`` configurable in the ``config:`` block.

func m4ConfigureOptions*(syscmdShell = "/bin/sh"): seq[string] =
  ## The ``./configure`` flags, rendered from the configurables so the
  ## build and the contract test cannot disagree.
  @[
    "--with-syscmd-shell=" & syscmdShell,
    "--without-libsigsegv",
  ]

proc m4SyscmdShell*(): string =
  ## The ``syscmdShell`` configurable, read through the key-only reader so a
  ## misspelt key fails instead of answering with a default.
  readConfigurable[string](M4SyscmdShellConfigKey)

package m4Source:
  versions:
    "1.4.21":
      sourceRevision = "v1.4.21"
      sourceUrl = "https://ftp.gnu.org/gnu/m4/m4-1.4.21.tar.xz"
      sourceRepository = "https://git.savannah.gnu.org/git/m4.git"

  fetch:
    url: "https://ftp.gnu.org/gnu/m4/m4-1.4.21.tar.xz"
    sha256: "f25c6ab51548a73a75558742fb031e0625d6485fe5f9155949d6486a2408ab66"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"

  config:
    ## Shell the ``syscmd`` and ``esyscmd`` builtins run (upstream default).
    syscmdShell: string = "/bin/sh"

  executable m4:
    ## ``bin/m4``, the macro processor.
    discard

  build:
    setCurrentOwningPackageOverride("m4Source")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = m4ConfigureOptions(m4SyscmdShell()))
      discard pkg.executable("m4")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

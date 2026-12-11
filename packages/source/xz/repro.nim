## Source-from-tarball xz recipe: XZ Utils, the ``xz`` compressor /
## decompressor and the ``liblzma`` library.
##
## xz / liblzma sit at the foundation of source-tarball extraction and of
## every package format that uses an LZMA payload:
##
##   * Every recipe in this catalog whose ``fetch:`` names a ``.tar.xz``
##     archive unpacks it with ``tar -xf``, which runs ``xz`` for the
##     LZMA2 payload; the fetch edge declares ``xz`` for that reason.
##   * Recipes that name ``xz`` directly: ``tar`` runs it for ``-J``;
##     ``libtiff``, ``squashfs-tools`` and ``python3`` link ``liblzma``
##     (TIFF's LZMA codec, squashfs's xz compressor, Python's ``lzma``
##     module); the kernel's host-side objtool links it through libelf;
##     ``curl``, ``find`` and ``gzip`` declare it for their ``.tar.xz``
##     sources.
##   * RPM, pacman (``.pkg.tar.xz``), dpkg (``data.tar.xz``) and ostree
##     link ``liblzma`` or run ``xz`` for their payloads.
##
## ## Version: 5.8.5
##
## 5.8.5 (2026-12-03) is upstream's current stable release, from v5.8,
## the only branch upstream still releases from. It is the first release
## that carries the fix for every liblzma and xz advisory upstream lists:
##
##   * CVE-2025-31115: the multithreaded .xz decoder frees memory too early
##     on invalid input (5.3.3alpha to 5.8.0; fixed in 5.8.1). The previous
##     pin, 5.6.3, is affected.
##   * CVE-2026-34743: buffer overflow in ``lzma_index_append()`` (5.8.2
##     and older).
##   * GHSA-5qpq-xqfv-j9pg: invalid write when a decoder is reinitialized
##     after an allocation failure (5.8.3 and older).
##   * GHSA-vhhh-g38j-pr8q, GHSA-6237-3fq8-r2hg and GHSA-jvh7-x64f-69mg:
##     LZMA2 encoder data corruption, x86 BCJ filter deadlock and data
##     corruption, and threaded encoder reinitialization bugs (5.8.4 and
##     older).
##
## 5.6.0 and 5.6.1 carry the CVE-2024-3094 backdoor; never pin either.
##
## ## Source and digest
##
## The tarball is upstream's release asset on GitHub, where tukaani.org's
## download links point; tukaani.org itself does not serve the 5.8
## tarballs (``https://tukaani.org/xz/xz-5.8.5.tar.xz`` answers 404). The
## sha256 is of that 1,677,716-byte file. It was recorded after
## upstream's detached signature (``xz-5.8.5.tar.xz.sig``) verified as a
## good signature by the primary key of Lasse Collin
## <lasse.collin@tukaani.org>, fingerprint
## ``3690 C240 CE51 B467 0D30  AD1C 38EE 757D 6918 4620``: the key
## tukaani.org publishes at https://tukaani.org/misc/lasse_collin_pubkey.txt,
## and the key keys.openpgp.org and keyserver.ubuntu.com serve under that
## fingerprint verifies the same signature. The same key
## signs the annotated ``v5.8.5`` tag, and the Codeberg and SourceForge
## copies of the tarball have the same sha256. Every file in the tarball
## that is also in the tag's tree is identical to it except ``ChangeLog``
## (generated from the git log) and ``po/lv.po`` (merged at release time).
## The files only in the tarball are autotools, libtool and gettext
## output; ``m4/build-to-host.m4`` is gettext's serial-5 macro.
##
## The archive is ``.tar.xz``, as in Nixpkgs
## (``pkgs/by-name/xz/xz/package.nix``). Spack takes the SourceForge
## ``.tar.bz2`` of the same release.
##
## ## Build shape
##
## The c_cpp_autotools convention reads the ``fetch:`` block and lowers it
## into fetch + ``./configure`` + ``make`` + install actions through the
## ``autotools_package`` constructor in ``build:``; the ``executable`` and
## ``library`` blocks name the two artifacts it harvests.
##
## ## Artifacts
##
##   * ``xz``      -- ``/usr/bin/xz``, the compressor / decompressor CLI.
##   * ``libLzma`` -- ``liblzma.so`` (the upstream SONAME ``lzma``,
##                    PascalCased like ``libCrypto`` / ``libExpat``).
##
## xz also installs ``xzdec``, ``lzmadec``, ``lzmainfo``, the ``unxz`` /
## ``xzcat`` / ``lzma`` links and the ``xzdiff`` / ``xzgrep`` / ``xzless``
## scripts under ``/usr/bin/``; only the canonical binary and the library
## are recorded as artifacts.
##
## ## Configure options
##
##   * ``--disable-static`` -- shared ``liblzma`` only, unless the
##     ``staticLibrary`` configurable asks for the archive too.
##   * ``--disable-doc``    -- no documentation beyond the man pages.
##   * ``--disable-rpath``  -- no libtool RPATH; the install mirror embeds
##     a portable ``$ORIGIN`` path instead (hence ``patchelf``).
##
## NLS, threads and the sandbox keep upstream's defaults, as in Nixpkgs
## and Spack, neither of which sets them.
##
## ## Configurables
##
##   * ``staticLibrary: bool = false`` -- also build and install
##     ``liblzma.a`` (``--enable-static``). It mirrors Spack's
##     ``libs=static`` and Nixpkgs' ``enableStatic``. The default keeps the
##     shared-only build this recipe always had, which is also Nixpkgs'
##     default (its stdenv passes ``--disable-static``); Spack builds both
##     by default. There is no static-only build (Nixpkgs ``enableStatic``
##     passes ``--disable-shared``) because the ``libLzma`` artifact and
##     the ``xz`` CLI use the shared library. Spack's ``pic`` variant only
##     affects that static archive and is not mirrored.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  XzVersion* = "5.8.5"
  XzSourceUrl* =
    "https://github.com/tukaani-project/xz/releases/download/v" & XzVersion &
    "/xz-" & XzVersion & ".tar.xz"
  XzSourceHash* =
    "753b33d20371fc0765e202763ef7771000b255fcb0b73951cf8c2baa86be47d2"
  XzSourceRepository* = "https://github.com/tukaani-project/xz.git"
  XzStaticLibraryConfigKey* = "package.xzSource.staticLibrary"

# ---------------------------------------------------------------------------
# Package declaration
# ---------------------------------------------------------------------------

func xzConfigureOptions*(staticLibrary: bool): seq[string] =
  ## The configure options for one choice of the configurables.
  @[if staticLibrary: "--enable-static" else: "--disable-static",
    "--disable-doc", "--disable-rpath"]

proc xzConfigureOptions*(): seq[string] =
  ## The configure options for the configurables as currently set. Read
  ## through the key-only reader, so a misspelt key fails instead of
  ## quietly answering with a default.
  xzConfigureOptions(readConfigurable[bool](XzStaticLibraryConfigKey))

package xzSource:
  ## From-source xz / liblzma. Every ``.tar.xz`` extraction runs ``xz``;
  ## every package format with an LZMA payload (rpm / pacman / dpkg /
  ## ostree) links ``liblzma``.
  ##
  ## Tier-2b c_cpp_autotools convention consumer: the ``fetch:`` block
  ## and the ``autotools_package`` constructor in ``build:`` lower into
  ## fetch + configure + make + install actions. One-executable +
  ## one-library artifact recipe.

  versions:
    ## Pinned upstream release. ``sourceRevision`` is its signed tag and
    ## ``sourceRepository`` upstream's primary Git repository.
    "5.8.5":
      sourceRevision = "v" & XzVersion
      sourceUrl = XzSourceUrl
      sourceRepository = XzSourceRepository

  fetch:
    ## Upstream's release tarball; see "Source and digest" above for how
    ## the sha256 was checked against upstream's signature.
    url: XzSourceUrl
    sha256: XzSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## autoconf generates the upstream ``configure`` script when the
    ## release tarball ships a stale ``configure.ac``. xz's release
    ## tarball pre-generates ``configure`` but the convention's
    ## fallback re-runs ``autoconf`` if the script is missing.
    "autoconf"
    ## automake provides the ``Makefile.in`` templates the release
    ## tarball pre-generates.
    "automake"
    ## libtool provides the ``./libtool`` shim the autotools build
    ## drives for ``--disable-static`` to honour the shared-only build
    ## semantics correctly.
    "libtool"
    ## make is the build-system driver — the c_cpp_autotools convention's
    ## compile action invokes ``make`` after ``./configure``.
    "make"
    ## gcc is the host C toolchain — xz is C99 with assembly fast-paths
    ## on x86_64 for the LZMA2 inner loops.
    "gcc >=11"
    ## pkg-config is used by the autotools configure step to probe for
    ## gettext's libintl when NLS is enabled (default on).
    "pkg-config"
    "awk"
    "cmp"
    "diff"
    ## gettext provides ``libintl`` for the NLS message-catalog
    ## machinery xz's CLI uses for translated error messages.
    "gettext >=0.21"
    ## The install mirror embeds a portable $ORIGIN path so the xz CLI
    ## resolves the liblzma built in the same source package.
    "patchelf"

  config:
    ## Also build and install the static ``liblzma.a``
    ## (``--enable-static``). Off by default: the shared library only.
    staticLibrary: bool = false

  executable xz:
    ## ``/usr/bin/xz`` — the canonical LZMA2 compressor / decompressor
    ## CLI consumed by ``tar -xf`` for ``.tar.xz`` payloads + every
    ## distro packager's payload-extraction path.
    discard

  library libLzma:
    ## ``liblzma.so`` — the C library that linked consumers (rpm /
    ## dpkg / pacman / ostree / kernel module-load) reach for instead
    ## of shelling out to the ``xz`` CLI. The upstream SONAME ``lzma``
    ## is PascalCased to ``libLzma`` per the libCrypto / libExpat /
    ## libGlib2 / libGnutls precedent of preserving the canonical
    ## ``lib`` prefix while PascalCasing the SONAME body.
    discard

  build:
    ## The ``autotools_package`` constructor with the options the
    ## configurables select.
    setCurrentOwningPackageOverride("xzSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src", configureOptions = xzConfigureOptions())
      discard pkg.executable("xz")
      discard pkg.library("libLzma")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## TODO(M9.R.5b): derive runtime closure from pkg-config /
    ## DT_NEEDED inspection of the linked artifacts. Empty until
    ## the M9.R.5b per-recipe pass populates per-output ELF
    ## interrogation.
    discard

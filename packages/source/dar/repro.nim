## dar built from upstream's release tarball.
##
## dar (Disk ARchive) makes full, differential, incremental and decremental
## backups into archives it can compress and encrypt per file, cut into
## fixed-size slices and describe with a catalogue it can isolate from the
## archive. The recipe builds the six programs -- `dar`, `dar_manager`,
## `dar_xform`, `dar_slave`, `dar_cp` and `dar_split` -- and the shared
## library libdar64 they link.
##
## ## What the version pins
##
## 2.8.6 (2026-08-19), the latest release of the 2.8 branch, which upstream
## marks stable; 2.9 is still in development. The tarball is upstream's
## SourceForge release file. The SHA-256 below is the one SourceForge
## publishes for that file, and it matches the bytes downloaded here; the
## tarball's detached signature, `dar-2.8.6.tar.gz.sig`, verifies against
## upstream's signing key (fingerprint 1BE4 7606 A74F 178C 7328 43B0 5F64
## 5B19 16D5 6546). Not built (no `repro` build of this recipe has completed yet).
##
## ## Configuration
##
## The tarball ships a generated `configure`, so nothing is regenerated.
## That `configure` probes for every optional library and drops the feature
## without an error when the library is missing. The recipe names each
## feature instead, so what gets built does not depend on what the build host
## happens to have:
##
## * zlib, bzip2, xz (liblzma), zstd, lzo and libgcrypt are enabled with
##   `--enable-...-linking`, which makes configure fail when one is missing
##   instead of building a dar that cannot read such archives.
## * lz4, gpgme, libargon2, librsync, libcurl, libssh, libthreadar and
##   librhash are disabled: none of them is a declared dependency. Disabling
##   librsync, libcurl and libssh also keeps configure out of the three
##   checks that drop the caller's `CPPFLAGS` (they restore it from a
##   misspelled variable).
## * `--disable-nodump-flag` (the feature needs the e2fsprogs headers) and
##   `ac_cv_lib_cap_cap_get_proc=no` (configure links libcap whenever it
##   finds it, and has no switch for it) keep two more host probes out.
## * `--disable-upx`, `--disable-build-html` and `--disable-python-binding`
##   keep configure from acting on upx, doxygen, groff or pybind11 found on
##   PATH; `--disable-dar-static` and `--disable-static` build only the
##   shared library and the programs that link it.
## * `--disable-birthtime`, as nixpkgs passes it.
##
## `dar -V` prints the date it was compiled (`__DATE__`), so the build runs
## with `SOURCE_DATE_EPOCH` set to the release date.
##
## ## Prior art
##
## nixpkgs (pkgs/by-name/da/dar) builds the same 2.8.6 tarball against the
## same compression libraries and libgcrypt, and also links curl, librsync,
## libthreadar, gpgme, libargon2, lz4 and, on Linux, attr and e2fsprogs. Its
## flags are `--disable-birthtime --disable-upx --disable-dar-static
## --disable-build-html --enable-threadar`, and it has no feature switches,
## so there are no options to mirror in `config:`. This recipe leaves out
## the libraries the catalog does not build (libthreadar, librsync, gpgme,
## libargon2, lz4), curl (dar uses it only for FTP and SFTP repositories,
## which also need libthreadar), and attr and e2fsprogs: extended attributes
## come from glibc's `sys/xattr.h` without libattr, and the nodump flag is
## off as above. Spack has no dar package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DarVersion* = "2.8.6"
  DarSourceUrl* =
    "https://downloads.sourceforge.net/project/dar/dar/" & DarVersion &
      "/dar-" & DarVersion & ".tar.gz"
  DarSourceHash* =
    "d56caeb6c86f751cb454d8fef45f3daecc508f208290d9f51e8c75bba5dc46c5"
  DarSourceRepository* = "https://github.com/Edrusb/DAR"
  DarReleaseEpoch* = "1787097600"
    ## 2026-08-19T00:00:00Z, the release date, for `SOURCE_DATE_EPOCH`.
  DarRequiredLibraryOptions* = [
    "--enable-libz-linking",
    "--enable-libbz2-linking",
    "--enable-libxz-linking",
    "--enable-libzstd-linking",
    "--enable-liblzo2-linking",
    "--enable-libgcrypt-linking",
  ]
    ## Each makes configure fail if its library is missing.
  DarDisabledLibraryOptions* = [
    "--disable-liblz4-linking",
    "--disable-gpgme-linking",
    "--disable-libargon2-linking",
    "--disable-librsync-linking",
    "--disable-libcurl-linking",
    "--disable-libssh-linking",
    "--disable-threadar",
    "--disable-librhash-linking",
  ]
  DarFixedOptions* = [
    "--disable-static",
    "--disable-dar-static",
    "--disable-upx",
    "--disable-build-html",
    "--disable-python-binding",
    "--disable-birthtime",
    "--disable-nodump-flag",
    "ac_cv_lib_cap_cap_get_proc=no",
  ]
  DarNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "awk",
    "sed",
    "grep",
  ]
  DarBuildDeps* = [
    "zlib",
    "bzip2",
    "xz",
    "zstd >=1.3",
    "lzo",
    "libgcrypt >=1.6",
    "libgpg-error",
  ]

func darConfigureOptions*(): seq[string] =
  ## Every option the recipe hands `configure`, in a fixed order.
  result = @DarRequiredLibraryOptions
  result.add(@DarDisabledLibraryOptions)
  result.add(@DarFixedOptions)

package darSource:
  versions:
    "2.8.6":
      sourceRevision = "v" & DarVersion
      sourceUrl = DarSourceUrl
      sourceRepository = DarSourceRepository

  fetch:
    url: DarSourceUrl
    sha256: DarSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## dar is C++14; configure stops without a compiler that accepts it.
    "gcc >=11"
    ## configure asks pkg-config first for each library and falls back to
    ## a plain link test.
    "pkg-config"
    ## The generated configure and libtool script.
    "awk"
    "sed"
    "grep"

  buildDeps:
    "zlib"
    "bzip2"
    ## liblzma, for xz compression.
    "xz"
    ## configure requires zstd 1.3.0 or later.
    "zstd >=1.3"
    "lzo"
    ## Strong encryption and hashing. Older than 1.6.0 configure warns of a
    ## hash bug; libgpg-error is linked beside it.
    "libgcrypt >=1.6"
    "libgpg-error"

  config:
    discard

  executable dar:
    ## `usr/bin/dar`; `dar_manager`, `dar_xform`, `dar_slave`, `dar_cp` and
    ## `dar_split` are installed beside it.
    discard

  library libDar64:
    ## `libdar64.so.7000` (libdar 7.0.5 in its 64-bit integer mode), with its
    ## headers under `include/dar` and `libdar64.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("darSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = darConfigureOptions(),
        extraEnv = @[("SOURCE_DATE_EPOCH", DarReleaseEpoch)])
      discard pkg.executable("dar")
      discard pkg.library("libDar64")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

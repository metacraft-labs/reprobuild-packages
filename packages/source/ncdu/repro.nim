## `ncdu` built from the upstream 1.22 release source distribution.
##
## A source realization of the `ncdu` identity under
## `packages/interfaces/ncdu`. It links the catalog's `ncurses` and nothing
## else.
##
## ## What the version pins
##
## 1.22, the newest release of the C implementation. Upstream also
## maintains a 2.x line, a rewrite in Zig; this catalog has no Zig
## toolchain recipe to build it with. The 1.x line is still maintained and
## reads and writes the same export format.
##
## ## Where the digest comes from
##
## Upstream lists a SHA-256 for each tarball on its download page; the
## digest below is the one listed for `ncdu-1.22.tar.gz`, and the downloaded
## bytes hash to it. Spack's builtin `ncdu` package pins the same digest.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Prior art, and where this differs
##
## Neither Spack nor nixpkgs exposes a build option for the 1.x line, and
## this recipe offers none. Spack's package passes
## `--with-ncurses=<prefix>`, which ncdu's configure reads as "link the
## narrow `libncurses`"; this recipe keeps upstream's default, the
## wide-character library, which is the only one the catalog's ncurses
## builds and the one that displays UTF-8 file names. nixpkgs' `ncdu_1`
## builds a community fork's 1.23.0 tag with `autoreconfHook`; this recipe
## builds the upstream release tarball, whose generated `configure` needs
## no autotools.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NcduVersion* = "1.22"
  NcduSourceUrl* = "https://dev.yorhel.nl/download/ncdu-" & NcduVersion &
    ".tar.gz"
  NcduSourceSha256* =
    "0ad6c096dc04d5120581104760c01b8f4e97d4191d6c9ef79654fa3c691a176b"

  NcduConfigureOptions* = [
    "--disable-dependency-tracking",
    # Upstream's default, spelled out: the wide-character library.
    "--with-ncursesw",
    # The catalog's ncurses splits terminfo into `libtinfow` and installs no
    # pkg-config files, so ncursesw alone would not link. These two are
    # pkg.m4's documented stand-ins for the `ncursesw` module: configure
    # takes them instead of asking pkg-config, which could answer with the
    # build machine's own ncurses. pkg.m4 only accepts the pair when both
    # are non-empty; ncdu's configure applies `NCURSES_LIBS` and never
    # reads `NCURSES_CFLAGS`, and `_DEFAULT_SOURCE` is implied by the
    # `_GNU_SOURCE` it defines anyway.
    "NCURSES_CFLAGS=-D_DEFAULT_SOURCE",
    "NCURSES_LIBS='-lncursesw -ltinfow'",
  ]

package ncduSource:
  versions:
    "1.22":
      sourceRevision = "v" & NcduVersion
      sourceUrl = NcduSourceUrl
      sourceRepository = "https://code.blicky.net/yorhel/ncdu.git"

  fetch:
    url: NcduSourceUrl
    sha256: NcduSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Configure probes and generated-file transforms.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # configure runs PKG_PROG_PKG_CONFIG and stops when pkg-config is
    # missing, although the NCURSES_* pair below keeps it from being asked
    # about ncurses.
    "pkg-config"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    "ncurses"

  config:
    discard

  executable ncdu:
    discard

  build:
    setCurrentOwningPackageOverride("ncduSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @NcduConfigureOptions)
      discard pkg.executable("ncdu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses"

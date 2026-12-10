## elfutils built from its upstream release tarball.
##
## elfutils provides libelf (ELF object access), libdw (DWARF and
## process/core introspection), libasm, and the `eu-*` tools (`eu-readelf`,
## `eu-stack`, `eu-addr2line`, ...). perf, bpftrace, libbpf,
## systemd-coredump and the kernel's objtool link libelf or libdw.
##
## Source: elfutils 0.197, released 2026-10-20, from sourceware.org. Upstream
## publishes a `sha512.sum` beside each release; the tarball downloaded for
## this recipe matches its line for `elfutils-0.197.tar.bz2`, and the SHA-256
## pinned below was computed from those same verified bytes (Spack pins the
## same SHA-256 for 0.197).
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`
## against the catalog's zlib, bzip2, xz and zstd built from source;
## `eu-readelf --version` reports 0.197 and `pkg-config --modversion libelf
## libdw` reports 0.197. Digest and archive contents checked, recipe
## contract tests pass.
##
## Build: the release tarball ships a generated `configure` and every
## generated lexer, parser and table, so it needs no flex, bison or
## autoreconf. `m4` is still required: libcpu always runs it to generate the
## x86 disassembler tables. A C++ compiler is required for the demangler.
##
## Prior art mirrored:
##   * Nixpkgs `pkgs/by-name/el/elfutils/package.nix`: `--program-prefix=eu-`,
##     `--enable-deterministic-archives`, zlib/bzip2/xz/zstd always linked.
##     Its Alpine musl patches and its Nix-specific `NIX_DEBUG_INFO_DIRS`
##     patch are not carried: this recipe targets glibc, whose argp, fts and
##     obstack configure requires (musl would need argp-standalone, musl-fts
##     and musl-obstack).
##   * Spack `elfutils/package.py`: `-Werror` stripped from the generated
##     Makefiles so a newer GCC's new warnings do not fail the build; the
##     `nls` variant (default on) is offered here as the `nls` configurable.
##
## Deviation: debuginfod is off. Nixpkgs enables it where libarchive is
## available; Spack defaults it off. The server needs libmicrohttpd and
## libarchive, which this catalog does not carry, and the client would add
## libcurl and json-c to every libdw consumer. Both `--disable-debuginfod`
## and `--disable-libdebuginfod` are passed so configure never picks either
## up from the host.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ElfutilsVersion* = "0.197"
  ElfutilsSourceUrl* =
    "https://sourceware.org/elfutils/ftp/" & ElfutilsVersion &
      "/elfutils-" & ElfutilsVersion & ".tar.bz2"
  ElfutilsSourceHash* =
    "1fdf525f22dcf796d99a99ba3ea00a1f7b1ae5421bc62e8443a708920b99b904"
  ElfutilsSourceRepository* = "https://sourceware.org/git/elfutils.git"
  ElfutilsNlsConfigKey* = "package.elfutilsSource.nls"
  ElfutilsDeterministicArchivesConfigKey* =
    "package.elfutilsSource.deterministicArchives"
  ElfutilsSourcePatches* = [
    # Spack's `-Werror` removal, kept narrow: config/eu.am adds the flag
    # as `$(if $($(*F)_no_Werror),,-Werror)`, so only that exact form is
    # rewritten in the generated Makefile.in files.
    "find ./src -name Makefile.in -exec sed -i 's/,,-Werror)/,,)/g' {} +",
  ]
  ElfutilsNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "m4",
    "pkg-config",
    "gettext >=0.21",
    "awk",
    "sed",
    "grep",
    "diff",
    "find",
    "sort",
  ]
  ElfutilsBuildDeps* = [
    "zlib >=1.2",
    "bzip2 >=1.0",
    "xz >=5.4",
    "zstd >=1.5",
  ]

proc elfutilsConfigureOptions*(nls: bool = true;
                               deterministicArchives: bool = true): seq[string] =
  ## The configure flags for the given configurables. The compression
  ## libraries are requested with `=yes`, so a missing one fails configure
  ## instead of quietly building a libdw that cannot read compressed
  ## sections.
  result = @[
    "--libdir=/usr/lib",
    "--program-prefix=eu-",
    "--with-zlib=yes",
    "--with-bzlib=yes",
    "--with-lzma=yes",
    "--with-zstd=yes",
    "--disable-debuginfod",
    "--disable-libdebuginfod",
  ]
  if deterministicArchives:
    result.add("--enable-deterministic-archives")
  if not nls:
    result.add("--disable-nls")

proc elfutilsNlsRequested*(): bool =
  readConfigurable[bool](ElfutilsNlsConfigKey)

proc elfutilsDeterministicArchivesRequested*(): bool =
  readConfigurable[bool](ElfutilsDeterministicArchivesConfigKey)

package elfutilsSource:
  versions:
    "0.197":
      sourceRevision = "elfutils-" & ElfutilsVersion
      sourceUrl = ElfutilsSourceUrl
      sourceRepository = ElfutilsSourceRepository

  fetch:
    url: ElfutilsSourceUrl
    sha256: ElfutilsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## C11 with `__thread` and `stdatomic.h`; g++ for the demangler.
    "gcc >=11"
    ## libcpu generates its disassembler tables with m4 on every build.
    "m4"
    ## configure checks libzstd's version (for compression) through
    ## pkg-config.
    "pkg-config"
    ## msgfmt, for the translations the `nls` configurable keeps.
    "gettext >=0.21"
    ## configure and the generated Makefiles.
    "awk"
    "sed"
    "grep"
    "diff"
    ## The `-Werror` source patch.
    "find"
    ## libcpu's `%.mnemonics` rule pipes its table through `sort -u`.
    "sort"

  buildDeps:
    ## zlib is mandatory; bzip2, xz (liblzma) and zstd are the other
    ## compressed-section and compressed-file readers libdw and libdwfl
    ## link, all forced on.
    "zlib >=1.2"
    "bzip2 >=1.0"
    "xz >=5.4"
    "zstd >=1.5"

  config:
    ## Spack's `nls` variant: build and install the message catalogues.
    nls: bool = true
    ## Nixpkgs' `--enable-deterministic-archives`: `eu-ar` and `eu-ranlib`
    ## write zero timestamps, uids and gids by default.
    deterministicArchives: bool = true

  library libElf:
    ## `libelf.so.1`, `libelf.h`, `gelf.h`, `nlist.h` and `libelf.pc`.
    discard

  library libDw:
    ## `libdw.so.1`, the `elfutils/` headers and `libdw.pc`.
    discard

  library libAsm:
    ## `libasm.so.1`.
    discard

  executable `eu-readelf`:
    ## The tools install with the `eu-` prefix so they do not shadow
    ## binutils' `readelf`, `objdump`, `strings`, `nm`, ...
    discard

  build:
    setCurrentOwningPackageOverride("elfutilsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = elfutilsConfigureOptions(
          nls = elfutilsNlsRequested(),
          deterministicArchives = elfutilsDeterministicArchivesRequested()),
        srcPatches = @ElfutilsSourcePatches)
      discard pkg.library("libElf")
      discard pkg.library("libDw")
      discard pkg.library("libAsm")
      discard pkg.executable("eu-readelf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib >=1.2"
    "bzip2 >=1.0"
    "xz >=5.4"
    "zstd >=1.5"

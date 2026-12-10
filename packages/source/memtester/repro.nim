## memtester built from its upstream release source.
##
## memtester tests a process's share of RAM for faults: it locks the memory
## it is given and runs read/write patterns over it.
##
## Version 4.7.1 is the latest upstream release. Upstream publishes no
## checksums. The SHA-256 below is of the source tarball downloaded for this
## recipe; Nixpkgs and Debian record the same digest. Upstream keeps every
## release, the current one included, under `old-versions/`, the URL Nixpkgs
## and Spack use; the host redirects it to `pyropus.ca.`.
##
## Build status: built in the cloud sandbox (V2); `memtester 1M 1` passed.
##
## Prior art: Nixpkgs `pkgs/by-name/me/memtester/package.nix` and Spack
## `repos/spack_repo/builtin/packages/memtester/package.py`, at
## c96e97a94b23cbc6535fa60c6c2cd363ceb1246f and
## 6421b5b7866b8e356568a1fa2b7f83634cb27cb6. Neither exposes a build option
## (Spack has no variants) to mirror. As in both, `INSTALLPATH` selects the
## install root. Where it differs:
##
## * Upstream compiles and links through `conf-cc` and `conf-ld`, which
##   name `cc`. The recipe swaps in `gcc`, the declared compiler, and keeps
##   upstream's flags, as Spack does. Nixpkgs replaces both files with the
##   bare compiler, which drops `-O2`, the POSIX and large-file defines,
##   `-DTEST_NARROW_WRITES` and the link-time `-s`.
## * Upstream's Makefile has no `DESTDIR`, so `INSTALLPATH` carries it, and
##   the manual page moves from upstream's `man/man8` to `share/man/man8`.
##   The Nixpkgs fixup phase moves it the same way.
## * Spack packages 4.3.0 at most.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MemtesterVersion* = "4.7.1"
  MemtesterSourceUrl* =
    "https://pyropus.ca/software/memtester/old-versions/memtester-" &
      MemtesterVersion & ".tar.gz"
  MemtesterSourceHash* =
    "e427de663f7bd22d1ebee8af12506a852c010bd4fcbca1e0e6b02972d298b5bb"
  MemtesterSourceRepository* = "https://pyropus.ca/software/memtester/"
    ## Upstream has no public version control; releases are tarballs.
  MemtesterSourcePatches* = [
    # Anchored on the line start, so a second run leaves `gcc` alone.
    "sed -i '1s/^cc /gcc /' ./src/conf-cc ./src/conf-ld",
    "grep -q '^gcc -O2 ' ./src/conf-cc",
    "grep -q '^gcc -s$' ./src/conf-ld",
    "sed -i 's,$(INSTALLPATH)/man/,$(INSTALLPATH)/share/man/,g' ./src/Makefile",
    "grep -q 'share/man/man8' ./src/Makefile",
  ]
  MemtesterMakeVars* = [
    # Expanded by make, which receives DESTDIR on the same command line.
    "INSTALLPATH=$(DESTDIR)/usr",
  ]
  MemtesterNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "gzip",
    "sed",
    "grep",
  ]

package memtesterSource:
  versions:
    "4.7.1":
      sourceRevision = MemtesterVersion
      sourceUrl = MemtesterSourceUrl
      sourceRepository = MemtesterSourceRepository

  fetch:
    url: MemtesterSourceUrl
    sha256: MemtesterSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `make install` compresses the manual page.
    "gzip"
    ## The source preparation step edits the build files with sed and checks
    ## the edits with grep; upstream's system probe also runs sed.
    "sed"
    "grep"

  config:
    discard

  executable memtester:
    ## `/usr/bin/memtester` and its manual page.
    discard

  build:
    setCurrentOwningPackageOverride("memtesterSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MemtesterMakeVars,
        skipConfigure = true,
        srcPatches = @MemtesterSourcePatches)
      discard pkg.executable("memtester")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

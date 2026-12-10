## lcov 1.16 built from its upstream release archive.
##
## lcov is the gcov front end: `lcov` and `geninfo` collect `.gcda`/`.gcno`
## data into tracefiles, `genhtml` renders them as HTML, and `gendesc` and
## `genpng` are its helpers. Every tool is a Perl script.
##
## Version: 1.16, not the newer 2.x line. lcov 1.16 needs only core Perl
## modules (File::*, Getopt::Long, Cwd, Digest::MD5, JSON::PP,
## IO::Uncompress::Gunzip); 2.x needs CPAN modules (Capture::Tiny,
## DateTime, Devel::Cover, ...) the catalog does not package.
##
## Source: the release asset `lcov-1.16.tar.gz` upstream attached to its
## `v1.16` GitHub release. The SHA-256 below was computed over bytes we
## downloaded from that URL (upstream publishes no checksum file). It matches
## the SHA-256 Spack records for the same URL, and the tarball embedded in
## upstream's own `lcov-1.16-1.src.rpm` release asset.
##
## Build: upstream ships a plain Makefile whose default target only prints
## help; `make install` copies the scripts and man pages and stamps the
## version into them. The version comes from the archive's `.version`; it is
## passed on the command line too, so a surrounding git checkout cannot
## replace it with `git describe` output. `LCOV_PERL_PATH` is emptied so the
## scripts keep upstream's `#!/usr/bin/env perl` line instead of naming the
## build host's Perl. `lcovrc` goes to `/etc`, the path the tools read.
##
## Runtime: Perl, plus `gcov` from the compiler that produced the coverage
## data; `genpng` (and `genhtml --frames`) also wants Perl's optional GD
## module. nixpkgs' 1.16 package added PerlIO::gzip, JSON and GD to the
## scripts' module path; the catalog packages none of them, and lcov falls
## back to the core JSON::PP and IO::Uncompress::Gunzip. Spack's `xs` and
## `doc` variants exist only for lcov 2.5 and later.
##
## Status: built in the cloud sandbox (V2); smoke-tested by capturing a gcov run
## of a small program with `lcov` and rendering it with `genhtml`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LcovVersion* = "1.16"
  LcovSourceRepository* = "https://github.com/linux-test-project/lcov"
  LcovSourceUrl* =
    LcovSourceRepository & "/releases/download/v" & LcovVersion &
      "/lcov-" & LcovVersion & ".tar.gz"
  LcovSourceHash* =
    "987031ad5528c8a746d4b52b380bc1bffe412de1f2b9c2ba5224995668e3240b"
  LcovMakeVars* = [
    "PREFIX=/usr",
    "CFG_DIR=/etc",
    "VERSION=1.16",
    "RELEASE=1",
    "FULL=1.16",
    "LCOV_PERL_PATH=",
  ]
  LcovExecutables* = ["lcov", "genhtml", "geninfo", "genpng", "gendesc"]
  LcovNativeBuildDeps* = [
    "make",
    "bash",
    "perl >=5.8",
    "env",
    "install-file",
    "dirname",
    "sed",
    "mv",
    "touch",
    "mktemp",
  ]
  LcovRuntimeDeps* = [
    "perl >=5.8",
  ]

package lcovSource:
  versions:
    "1.16":
      sourceRevision = "v1.16"
      sourceUrl = LcovSourceUrl
      sourceRepository = LcovSourceRepository

  fetch:
    url: LcovSourceUrl
    sha256: LcovSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## `bin/install.sh` and `bin/get_version.sh` are bash scripts, started
    ## through `#!/usr/bin/env bash`.
    "bash"
    ## `bin/updateversion.pl` stamps the version into the installed files.
    "perl >=5.8"
    "env"
    ## `bin/install.sh` runs `install -d`, `install -p` and `dirname`, and
    ## rewrites shebangs with `sed` when `LCOV_PERL_PATH` is set.
    "install-file"
    "dirname"
    "sed"
    ## `bin/updateversion.pl` replaces each file with `mv` and restores its
    ## date with `touch`.
    "mv"
    "touch"
    ## The Makefile evaluates `TMP_DIR := $(shell mktemp -d)`.
    "mktemp"

  buildDeps:
    discard

  config:
    discard

  executable lcov:
    discard

  executable genhtml:
    discard

  executable geninfo:
    discard

  executable genpng:
    discard

  executable gendesc:
    discard

  build:
    setCurrentOwningPackageOverride("lcovSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LcovMakeVars,
        skipConfigure = true)
      for name in LcovExecutables:
        discard pkg.executable(name)
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "perl >=5.8"

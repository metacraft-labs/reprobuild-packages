## `pgformatter` from source.
##
## Built in the cloud sandbox (V2): `repro build` of this directory with
## path-provisioned tools installed `usr/bin/pg_format` (first line
## `#!/usr/bin/env perl`), its three modules under `usr/bin/lib/pgFormatter`
## and four man pages, with no `.packlist`, no `perllocal.pod` and no Nix
## store path in any file. `pg_format --version` prints `pg_format version
## 5.11`, and upstream's own regression suite (`t/02_regress.t`, 83 tests)
## passes when pointed at the installed program. The archive host was not
## reachable from the sandbox, so the fetch step was handed the reproduced
## archive and checked it against the digest below. The fleet build (V3)
## has not run.
##
## ## Where the source comes from
##
## The GitHub archive of the `v5.11` tag (commit
## `12b7750c9aff700c8df75d7643ba055e9a7d9311`). Its SHA-256 is the one
## Homebrew's pgformatter package records for that URL, and a `git archive`
## of the tag, gzipped with `gzip -n`, reproduces it byte for byte
## (2026-12-10). Debian's `pgformatter_5.11.orig.tar.gz` holds the same tree
## under a different top directory.
##
## ## What gets built
##
## Nothing is compiled. `pg_format` is a Perl program and its three modules
## under `lib/pgFormatter/` use Perl's core modules only (`CGI.pm`, which
## needs the CPAN `CGI` and `JSON` modules, is loaded only when the program
## runs as a CGI script). The package's `Makefile.PL` is a stock
## ExtUtils::MakeMaker one: it writes a `Makefile` whose `all` target copies
## the program and modules into `blib/` and renders the man pages with
## Pod::Man, and whose `pure_install` target installs them.
##
## `Makefile.PL` accepts only `INSTALLDIRS` and `DESTDIR` and consumes every
## other argument itself, so the install layout is given to `make` instead,
## as variables of the generated `Makefile`:
##
## * the program in `/usr/bin` and its modules in `/usr/bin/lib`, because
##   `pg_format` finds them through `use lib "$FindBin::RealBin/lib"`;
## * the man pages in `/usr/share/man/man1` and `/usr/share/man/man3`.
##
## `FIXIN=true` turns off MakeMaker's rewrite of the program's `#!` line to
## the absolute path of the Perl that ran `Makefile.PL`, so the installed
## program keeps upstream's `#!/usr/bin/env perl` and runs under the Perl on
## `PATH`, the one `runtimeDeps:` provides. The `.packlist` `pure_install`
## writes records the staging directory's absolute paths, so it is removed.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/pg/pgformatter/package.nix` at
## `addf7cf5f383a3101ecfba091b98d0a1263dc9b8` (5.6, the catalog's pinned
## nixpkgs) and at `f13cc2263db2091fb4650f8029eb334455cbde33` (5.11). Spack
## has no pgformatter package (spack-packages at
## `6421b5b7866b8e356568a1fa2b7f83634cb27cb6`). Mirrored: `INSTALLDIRS=vendor`
## (nixpkgs' `makeMakerFlags`), the `pure_install` target, which unlike
## `install` writes no timestamped `perllocal.pod`, and the
## `INSTALLVENDORLIB=bin/lib`, `INSTALLVENDORBIN=bin`,
## `INSTALLVENDORSCRIPT=bin`, `INSTALLVENDORMAN1DIR=share/man/man1` and
## `INSTALLVENDORMAN3DIR=share/man/man3` layout nixpkgs patches into
## `Makefile.PL`, here under `/usr` and passed to `make`. Not mirrored:
## nixpkgs' rewrite of the `#!` line to its own Perl (see `FIXIN` above), and
## its test run (`autotools_package` runs no tests).
##
## ## What the version pins
##
## 5.11, the latest release. The package interface
## `packages/interfaces/pgformatter` realizes it from nixpkgs, whose pinned
## revision carries 5.6.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PgformatterVersion* = "5.11"
  PgformatterSourceUrl* =
    "https://github.com/darold/pgFormatter/archive/refs/tags/v" &
    PgformatterVersion & ".tar.gz"
  PgformatterSourceSha256* =
    "563619e13294b3db55d7a98a761786024ea3609d007fa94654a69a7346b8fd67"
  ## Writes `Makefile` beside `Makefile.PL`; `skipConfigure` then copies the
  ## configured tree into the build directory.
  PgformatterConfigure* =
    "( cd ./src && perl Makefile.PL INSTALLDIRS=vendor )"
  PgformatterMakeVars* = @["FIXIN=true"]
  PgformatterInstallLayout* = @[
    "INSTALLVENDORLIB=/usr/bin/lib",
    "INSTALLVENDORARCH=/usr/bin/lib",
    "INSTALLVENDORBIN=/usr/bin",
    "INSTALLVENDORSCRIPT=/usr/bin",
    "INSTALLVENDORMAN1DIR=/usr/share/man/man1",
    "INSTALLVENDORMAN3DIR=/usr/share/man/man3",
  ]
  PgformatterDropPacklist* =
    "rm -rf \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/lib/auto\""

package pgformatterSource:
  versions:
    "5.11":
      sourceRevision = "v" & PgformatterVersion
      sourceUrl = PgformatterSourceUrl
      sourceRepository = "https://github.com/darold/pgFormatter.git"

  fetch:
    url: PgformatterSourceUrl
    sha256: PgformatterSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## Runs `Makefile.PL`, and the generated `Makefile` runs Perl for every
    ## step that is not a plain copy.
    "perl"
    "make"

  config:
    discard

  executable pg_format:
    discard

  build:
    setCurrentOwningPackageOverride("pgformatterSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        srcPatches = @[PgformatterConfigure],
        makeVars = PgformatterMakeVars,
        installTarget = "pure_install",
        installMakeVars = PgformatterInstallLayout,
        postInstallCommands = @[PgformatterDropPacklist])
      discard pkg.executable("pg_format")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `pg_format` is a Perl program: `#!/usr/bin/env perl`.
    "perl"

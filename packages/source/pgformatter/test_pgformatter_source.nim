## The `pgformatter` from-source recipe.
##
## pgFormatter is a Perl program installed by ExtUtils::MakeMaker. The facts
## a bump or a refactor could break without the recipe failing to compile:
## the tag archive and its digest, that nothing here needs a C compiler, that
## the program's modules land where `use lib "$FindBin::RealBin/lib"` looks,
## and that the installed program runs under the Perl on `PATH`.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

suite "pgformatter source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("pgformatterSource")
    check spec.url ==
      "https://github.com/darold/pgFormatter/archive/refs/tags/v5.11.tar.gz"
    check spec.hashHex ==
      "563619e13294b3db55d7a98a761786024ea3609d007fa94654a69a7346b8fd67"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip, `Makefile.PL` would land a level deep.
    check spec.extractStrip == 1

  test "publishes the pg_format command":
    let artifacts = registeredArtifacts("pgformatterSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "pgformatterSource"
    check artifacts[0].artifactName == "pg_format"
    check artifacts[0].kind == dakExecutable

  test "needs Perl and make, and no compiler":
    check registeredAuthoredNativeBuildDeps("pgformatterSource") ==
      @["perl", "make"]
    let deps = registeredNativeBuildDeps("pgformatterSource")
    for absent in ["gcc", "clang", "cmake", "pkg-config", "pkgconf"]:
      check not deps.anyIt(it.startsWith(absent))

  test "runs under Perl at run time":
    check registeredRuntimeDeps("pgformatterSource") == @["perl"]

  test "installs the modules where pg_format looks for them":
    # `use lib "$FindBin::RealBin/lib"`: the modules sit in `lib/` beside
    # the program, as nixpkgs lays them out.
    check "INSTALLVENDORSCRIPT=/usr/bin" in PgformatterInstallLayout
    check "INSTALLVENDORLIB=/usr/bin/lib" in PgformatterInstallLayout
    check PgformatterConfigure.contains("INSTALLDIRS=vendor")

  test "keeps upstream's #! line":
    # MakeMaker's fixin would write the build Perl's absolute path into the
    # installed program.
    check "FIXIN=true" in PgformatterMakeVars

  test "leaves no staging path behind":
    check PgformatterDropPacklist.contains("/usr/bin/lib/auto")

  test "pins the latest release":
    check PgformatterVersion == "5.11"

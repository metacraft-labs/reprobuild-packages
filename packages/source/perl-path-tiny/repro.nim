## Path::Tiny, a small file path utility for Perl. The code generators of
## Freecell Solver and Black Hole Solver read and write their sources with
## it.
##
## * Source: https://cpan.metacpan.org/authors/id/D/DA/DAGOLDEN/Path-Tiny-0.150.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author DAGOLDEN, whose PAUSE signature
##   verifies); the bytes downloaded here hash the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
##   `PERL` and `FULLPERL` name the `perl` found on `PATH`, as Nixpkgs
##   does, so that `make`, `make test` and `make install` run the same
##   `perl` as `Makefile.PL` (the catalog's `perl` is a wrapper that sets
##   its library paths).
## * Prior art, read at nixpkgs 806979de5e2db0e1edf5515a9dafbaaf23842fcf and
##   spack-packages 8dae3aff7ae3aef11a43261096832aa5ea7f602d:
##   Nixpkgs `perlPackages.PathTiny` (0.144, tests off) and Spack
##   `perl-path-tiny` (0.146). 0.150 is the current release. The optional
##   Unicode::UTF8 accelerator is left out, as in both.
## * Verification: built with `repro build` (path-provisioned tools) against
##   the catalog's `perl` 5.40.0, itself built from source.
##   `packages/source/perl-moo/tests/verify_composed_perl.py` then composed
##   `/usr` from the catalog's `perl`, `libxcrypt` and these modules, mounted
##   it over `/usr` in a private mount namespace, and ran `perl -MMoo
##   -MPath::Tiny -MTemplate -e1` and a program using a Moo role and modifier,
##   Path::Tiny and a Template expansion, with every module loaded from
##   `/usr/lib/perl5`; without `PERL5LIB` the same `perl` did not find Moo.
##   The contract tests check the fetch, the dependencies and the build
##   actions.

import repro_project_dsl
import ../perl_module_support

package perlPathTinySource:
  versions:
    "0.150":
      sourceRevision = "0.150"
      sourceUrl = "https://cpan.metacpan.org/authors/id/D/DA/DAGOLDEN/Path-Tiny-0.150.tar.gz"
      sourceRepository = "https://github.com/dagolden/Path-Tiny"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/D/DA/DAGOLDEN/Path-Tiny-0.150.tar.gz"
    sha256: "ff20713d1a14d257af9c78209001f40dc177e4b9d1496115cbd8726d577946c7"
    extractStrip: 1

  nativeBuildDeps:
    "perl >=5.40"
    "make"
    "sh"
    "mkdir"
    "rm"
    "find"
    "cat"
    "chmod"
    "mv"
    "cp"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-path-tiny`:
    ## Prints the module search path of Path::Tiny and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-path-tiny",
        configureArgs = [
          "PERL=\"$(command -v perl)\"",
          "FULLPERL=\"$(command -v perl)\""],
        runTests = readConfigurable[bool]("package.perlPathTinySource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "readlink"

## Sub::Quote and Sub::Defer, which build Perl subroutines from quoted
## source and defer their compilation. Moo generates its constructors and
## accessors with them.
##
## * Source: https://cpan.metacpan.org/authors/id/H/HA/HAARG/Sub-Quote-2.006009.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author HAARG, whose PAUSE signature
##   verifies); the bytes downloaded here hash the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
##   `PERL` and `FULLPERL` name the `perl` found on `PATH`, as Nixpkgs
##   does, so that `make`, `make test` and `make install` run the same
##   `perl` as `Makefile.PL` (the catalog's `perl` is a wrapper that sets
##   its library paths).
## * Prior art, read at nixpkgs 806979de5e2db0e1edf5515a9dafbaaf23842fcf and
##   spack-packages 8dae3aff7ae3aef11a43261096832aa5ea7f602d:
##   Nixpkgs `perlPackages.SubQuote` (2.006008, with Test::Fatal as a test
##   input, which the tests no longer use) and Spack `perl-sub-quote`
##   (2.006008). 2.006009 is the current release.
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

package perlSubQuoteSource:
  versions:
    "2.006009":
      sourceRevision = "2.006009"
      sourceUrl = "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Sub-Quote-2.006009.tar.gz"
      sourceRepository = "https://github.com/moose/Sub-Quote"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Sub-Quote-2.006009.tar.gz"
    sha256: "967282d54d2d51b198c67935594f93e4dea3e54d1e5bced158c94e29be868a4b"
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

  executable `perl-sub-quote`:
    ## Prints the module search path of Sub::Quote and Sub::Defer and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-sub-quote",
        configureArgs = [
          "PERL=\"$(command -v perl)\"",
          "FULLPERL=\"$(command -v perl)\""],
        runTests = readConfigurable[bool]("package.perlSubQuoteSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "readlink"

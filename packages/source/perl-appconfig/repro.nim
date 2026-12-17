## AppConfig, a Perl module for reading configuration files and command
## line arguments. The Template Toolkit's `tpage` and `ttree` read their
## options through it.
##
## * Source: https://cpan.metacpan.org/authors/id/N/NE/NEILB/AppConfig-1.71.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author NEILB, whose PAUSE signature
##   verifies); the bytes downloaded here hash the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
##   `PERL` and `FULLPERL` name the `perl` found on `PATH`, as Nixpkgs
##   does, so that `make`, `make test` and `make install` run the same
##   `perl` as `Makefile.PL` (the catalog's `perl` is a wrapper that sets
##   its library paths).
## * Prior art, read at nixpkgs 806979de5e2db0e1edf5515a9dafbaaf23842fcf and
##   spack-packages 8dae3aff7ae3aef11a43261096832aa5ea7f602d:
##   Nixpkgs `perlPackages.AppConfig` (1.71) and Spack `perl-appconfig`
##   (1.71). Same version and digest.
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

package perlAppconfigSource:
  versions:
    "1.71":
      sourceRevision = "1.71"
      sourceUrl = "https://cpan.metacpan.org/authors/id/N/NE/NEILB/AppConfig-1.71.tar.gz"
      sourceRepository = "https://github.com/neilb/AppConfig"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/N/NE/NEILB/AppConfig-1.71.tar.gz"
    sha256: "1177027025ecb09ee64d9f9f255615c04db5e14f7536c344af632032eb887b0f"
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

  executable `perl-appconfig`:
    ## Prints the module search path of AppConfig and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-appconfig",
        configureArgs = [
          "PERL=\"$(command -v perl)\"",
          "FULLPERL=\"$(command -v perl)\""],
        runTests = readConfigurable[bool]("package.perlAppconfigSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "readlink"

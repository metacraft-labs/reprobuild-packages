## Class::Method::Modifiers, which adds Moose-style `before`, `after` and
## `around` method modifiers to plain Perl classes. Moo builds its method
## modifiers on it.
##
## * Source: https://cpan.metacpan.org/authors/id/E/ET/ETHER/Class-Method-Modifiers-2.15.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author ETHER, whose PAUSE signature
##   verifies); the bytes downloaded here hash the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
##   `PERL` and `FULLPERL` name the `perl` found on `PATH`, as Nixpkgs
##   does, so that `make`, `make test` and `make install` run the same
##   `perl` as `Makefile.PL` (the catalog's `perl` is a wrapper that sets
##   its library paths).
## * Prior art, read at nixpkgs 806979de5e2db0e1edf5515a9dafbaaf23842fcf and
##   spack-packages 8dae3aff7ae3aef11a43261096832aa5ea7f602d:
##   Nixpkgs `perlPackages.ClassMethodModifiers` (2.15, with Test::Fatal and
##   Test::Needs as test inputs, which 2.15's tests no longer use) and Spack
##   `perl-class-method-modifiers` (2.15). Same version and digest.
## * Verification: the contract tests check the fetch, the dependencies and
##   the build actions.
##   `packages/source/perl-moo/tests/verify_composed_perl.py` checks built
##   modules: it composes `/usr` from the catalog's `perl` and these modules
##   and runs `perl -MMoo -MPath::Tiny -MTemplate -e1` there.

import repro_project_dsl
import ../perl_module_support

package perlClassMethodModifiersSource:
  versions:
    "2.15":
      sourceRevision = "2.15"
      sourceUrl = "https://cpan.metacpan.org/authors/id/E/ET/ETHER/Class-Method-Modifiers-2.15.tar.gz"
      sourceRepository = "https://github.com/moose/Class-Method-Modifiers"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/E/ET/ETHER/Class-Method-Modifiers-2.15.tar.gz"
    sha256: "65cd85bfe475d066e9186f7a8cc636070985b30b0ebb1cde8681cf062c2e15fc"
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

  executable `perl-class-method-modifiers`:
    ## Prints the module search path of Class::Method::Modifiers and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-class-method-modifiers",
        configureArgs = [
          "PERL=\"$(command -v perl)\"",
          "FULLPERL=\"$(command -v perl)\""],
        runTests = readConfigurable[bool]("package.perlClassMethodModifiersSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

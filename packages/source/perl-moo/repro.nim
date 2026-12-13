## Moo, a light object system for Perl with Moose-compatible attributes,
## roles and method modifiers. Freecell Solver's code generators are
## written with it.
##
## * Source: https://cpan.metacpan.org/authors/id/H/HA/HAARG/Moo-2.005005.tar.gz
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
##   Nixpkgs `perlPackages.Moo` (2.005005; it also propagates
##   Module::Runtime, which Moo no longer loads) and Spack `perl-moo`
##   (2.005005). Same version and digest. The optional XS accelerator
##   Class::XSAccessor is left out, as in both.
## * Verification: the contract tests check the fetch, the dependencies and
##   the build actions.
##   `packages/source/perl-moo/tests/verify_composed_perl.py` checks built
##   modules: it composes `/usr` from the catalog's `perl` and these modules
##   and runs `perl -MMoo -MPath::Tiny -MTemplate -e1` there.

import repro_project_dsl
import ../perl_module_support

package perlMooSource:
  versions:
    "2.005005":
      sourceRevision = "2.005005"
      sourceUrl = "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Moo-2.005005.tar.gz"
      sourceRepository = "https://github.com/moose/Moo"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Moo-2.005005.tar.gz"
    sha256: "fb5a2952649faed07373f220b78004a9c6aba387739133740c1770e9b1f4b108"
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
    "perl-class-method-modifiers"
    "perl-role-tiny"
    "perl-sub-quote"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-moo`:
    ## Prints the module search path of Moo and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-moo",
        moduleDeps = ["perl-class-method-modifiers", "perl-role-tiny", "perl-sub-quote"],
        configureArgs = [
          "PERL=\"$(command -v perl)\"",
          "FULLPERL=\"$(command -v perl)\""],
        runTests = readConfigurable[bool]("package.perlMooSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"
    "perl-class-method-modifiers"
    "perl-role-tiny"
    "perl-sub-quote"

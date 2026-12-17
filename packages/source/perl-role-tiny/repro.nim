## Role::Tiny, a minimal implementation of roles (composable units of
## behaviour) for Perl classes. Moo's roles are built on it.
##
## * Source: https://cpan.metacpan.org/authors/id/H/HA/HAARG/Role-Tiny-2.002005.tar.gz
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
##   Nixpkgs `perlPackages.RoleTiny` (2.002004) and Spack `perl-role-tiny`
##   (2.002004). 2.002005 is the current release; it only modernises the
##   distribution's metadata and tests.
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

package perlRoleTinySource:
  versions:
    "2.002005":
      sourceRevision = "2.002005"
      sourceUrl = "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Role-Tiny-2.002005.tar.gz"
      sourceRepository = "https://github.com/moose/Role-Tiny"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Role-Tiny-2.002005.tar.gz"
    sha256: "4618ec524618c104dc28a8cc86af129a00cad282aea7f4c75060ba05d4c8f4d7"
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

  executable `perl-role-tiny`:
    ## Prints the module search path of Role::Tiny and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-role-tiny",
        configureArgs = [
          "PERL=\"$(command -v perl)\"",
          "FULLPERL=\"$(command -v perl)\""],
        runTests = readConfigurable[bool]("package.perlRoleTinySource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "readlink"

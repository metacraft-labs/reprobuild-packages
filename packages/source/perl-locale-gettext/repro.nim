## Locale::gettext, the Perl binding of the C library's gettext
## functions. po4a translates its own messages through it, and help2man needs
## it for `--locale`. `Makefile.PL` probes the C library for `gettext()` (glibc
## provides it; elsewhere it falls back to `-lintl`).
##
## The tests run with `LANG=C`, as in Nixpkgs: the three that need `msgfmt`
## and an installed non-C locale then skip themselves.
##
## * Source: https://cpan.metacpan.org/authors/id/P/PV/PVANDRY/Locale-gettext-1.07.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author PVANDRY); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * XS: compiled against the `perl` that builds it; run it with that
##   `perl` (the catalog's 5.40).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.LocaleGettext` (1.07: gettext as a build
##   input for libintl on non-glibc hosts, `LANG=C` so the tests that need an
##   installed non-C locale skip, tests on). Spack has no recipe.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

const PerlLocaleGettextEnvironment =
  "export LANG=C; "

package perlLocaleGettextSource:
  versions:
    "1.07":
      sourceRevision = "1.07"
      sourceUrl = "https://cpan.metacpan.org/authors/id/P/PV/PVANDRY/Locale-gettext-1.07.tar.gz"
      sourceRepository = "https://github.com/vandry/Perl-Locale-gettext"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/P/PV/PVANDRY/Locale-gettext-1.07.tar.gz"
    sha256: "909d47954697e7c04218f972915b787bd1244d75e3bd01620bc167d5bbc49c15"
    extractStrip: 1

  nativeBuildDeps:
    "perl >=5.40"
    "make"
    "gcc >=11"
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

  executable `perl-locale-gettext`:
    ## Prints the module search path of Locale::gettext and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-locale-gettext",
        environment = PerlLocaleGettextEnvironment,
        runTests = readConfigurable[bool]("package.perlLocaleGettextSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

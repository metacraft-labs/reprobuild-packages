## Class::Inspector, which answers questions about loaded Perl classes.
## File::ShareDir needs it at run time.
##
## * Source: https://cpan.metacpan.org/authors/id/P/PL/PLICEASE/Class-Inspector-1.36.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author PLICEASE); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.ClassInspector` (1.36: no inputs, tests on);
##   Spack `perl-class-inspector` (1.36, no variants).
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlClassInspectorSource:
  versions:
    "1.36":
      sourceRevision = "1.36"
      sourceUrl = "https://cpan.metacpan.org/authors/id/P/PL/PLICEASE/Class-Inspector-1.36.tar.gz"
      sourceRepository = "https://github.com/plicease/Class-Inspector"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/P/PL/PLICEASE/Class-Inspector-1.36.tar.gz"
    sha256: "cc295d23a472687c24489d58226ead23b9fdc2588e522f0b5f0747741700694e"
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

  executable `perl-class-inspector`:
    ## Prints the module search path of Class::Inspector and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-class-inspector",
        runTests = readConfigurable[bool]("package.perlClassInspectorSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

## Text::CharWidth, the Perl binding of `wcwidth()`. Text::WrapI18N
## needs it at run time.
##
## * Source: https://cpan.metacpan.org/authors/id/K/KU/KUBOTA/Text-CharWidth-0.04.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author KUBOTA); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * XS: compiled against the `perl` that builds it; run it with that
##   `perl` (the catalog's 5.40).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.TextCharWidth` (0.04: no inputs, tests on).
##   Spack has no recipe.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlTextCharwidthSource:
  versions:
    "0.04":
      sourceRevision = "0.04"
      sourceUrl = "https://cpan.metacpan.org/authors/id/K/KU/KUBOTA/Text-CharWidth-0.04.tar.gz"
      sourceRepository = "https://metacpan.org/dist/Text-CharWidth"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/K/KU/KUBOTA/Text-CharWidth-0.04.tar.gz"
    sha256: "abded5f4fdd9338e89fd2f1d8271c44989dae5bf50aece41b6179d8e230704f8"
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

  executable `perl-text-charwidth`:
    ## Prints the module search path of Text::CharWidth and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-text-charwidth",
        runTests = readConfigurable[bool]("package.perlTextCharwidthSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

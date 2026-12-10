## Pod::Parser, the POD parser base class Perl dropped from its core
## library in 5.32, with `podselect`. po4a's Pod and KernelHelp formats are
## built on it.
##
## * Source: https://cpan.metacpan.org/authors/id/M/MA/MAREKR/Pod-Parser-1.67.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author MAREKR); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.PodParser` (1.66: no inputs, tests on);
##   Spack `perl-pod-parser` (1.67, no variants). 1.67 is upstream's latest.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlPodParserSource:
  versions:
    "1.67":
      sourceRevision = "1.67"
      sourceUrl = "https://cpan.metacpan.org/authors/id/M/MA/MAREKR/Pod-Parser-1.67.tar.gz"
      sourceRepository = "https://metacpan.org/dist/Pod-Parser"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/M/MA/MAREKR/Pod-Parser-1.67.tar.gz"
    sha256: "5deccbf55d750ce65588cd211c1a03fa1ef3aaa15d1ac2b8d85383a42c1427ea"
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

  executable `perl-pod-parser`:
    ## Prints the module search path of Pod::Parser and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-pod-parser",
        runTests = readConfigurable[bool]("package.perlPodParserSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

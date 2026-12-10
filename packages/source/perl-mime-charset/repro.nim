## MIME::Charset, the charset tables Unicode::LineBreak needs at run
## time. Its bundled Module::Install offers optional Encode add-ons; the
## shared steps set `PERL_MM_USE_DEFAULT` and `PERL_AUTOINSTALL=--skipdeps`,
## so it neither prompts nor fetches them, as in Nixpkgs.
##
## * Source: https://cpan.metacpan.org/authors/id/N/NE/NEZUMI/MIME-Charset-1.013.1.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author NEZUMI); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.MIMECharset` (1.013.1: no inputs, tests
##   on). Spack has no recipe.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlMimeCharsetSource:
  versions:
    "1.013.1":
      sourceRevision = "1.013.1"
      sourceUrl = "https://cpan.metacpan.org/authors/id/N/NE/NEZUMI/MIME-Charset-1.013.1.tar.gz"
      sourceRepository = "https://github.com/hatukanezumi/MIME-Charset"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/N/NE/NEZUMI/MIME-Charset-1.013.1.tar.gz"
    sha256: "1bb7a6e0c0d251f23d6e60bf84c9adefc5b74eec58475bfee4d39107e60870f0"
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

  executable `perl-mime-charset`:
    ## Prints the module search path of MIME::Charset and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-mime-charset",
        runTests = readConfigurable[bool]("package.perlMimeCharsetSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

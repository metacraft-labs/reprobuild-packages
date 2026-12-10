## Syntax::Keyword::Try, the `try`/`catch` keyword. po4a 0.74's Text
## format uses it although po4a's metadata does not list it.
##
## * Source: https://cpan.metacpan.org/authors/id/P/PE/PEVANS/Syntax-Keyword-Try-0.31.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author PEVANS); the bytes downloaded here hash
##   the same.
## * Build: Module::Build through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * XS: compiled against the `perl` that builds it; run it with that
##   `perl` (the catalog's 5.40).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.SyntaxKeywordTry` (0.30: propagates
##   XSParseKeyword, tests on). Spack has no recipe. 0.31 is upstream's
##   latest.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlSyntaxKeywordTrySource:
  versions:
    "0.31":
      sourceRevision = "0.31"
      sourceUrl = "https://cpan.metacpan.org/authors/id/P/PE/PEVANS/Syntax-Keyword-Try-0.31.tar.gz"
      sourceRepository = "https://metacpan.org/dist/Syntax-Keyword-Try"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/P/PE/PEVANS/Syntax-Keyword-Try-0.31.tar.gz"
    sha256: "7bc6242d746378982a599b34de35f07d3decc9e09d5646f8fa3b87f459414a4a"
    extractStrip: 1

  nativeBuildDeps:
    "perl >=5.40"
    "gcc >=11"
    "sh"
    "mkdir"
    "rm"
    "find"
    "cat"
    "chmod"
    "mv"
    "cp"
    "perl-module-build"
    "perl-xs-parse-keyword"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-syntax-keyword-try`:
    ## Prints the module search path of Syntax::Keyword::Try and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-syntax-keyword-try",
        tool = pbtModuleBuild,
        moduleDeps = ["perl-xs-parse-keyword"],
        buildModuleDeps = ["perl-module-build"],
        runTests = readConfigurable[bool]("package.perlSyntaxKeywordTrySource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"
    "perl-xs-parse-keyword"

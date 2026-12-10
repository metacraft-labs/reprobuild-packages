## XS::Parse::Keyword, the keyword-plugin framework that
## Syntax::Keyword::Try is written in. It installs C headers for the modules
## built on it and finds them again through File::ShareDir.
##
## * Source: https://cpan.metacpan.org/authors/id/P/PE/PEVANS/XS-Parse-Keyword-0.51.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author PEVANS); the bytes downloaded here hash
##   the same.
## * Build: Module::Build through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * XS: compiled against the `perl` that builds it; run it with that
##   `perl` (the catalog's 5.40).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.XSParseKeyword` (0.48: built with
##   ExtUtilsCChecker, propagates FileShareDir, tests on). Spack has no
##   recipe. 0.51 is upstream's latest.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlXsParseKeywordSource:
  versions:
    "0.51":
      sourceRevision = "0.51"
      sourceUrl = "https://cpan.metacpan.org/authors/id/P/PE/PEVANS/XS-Parse-Keyword-0.51.tar.gz"
      sourceRepository = "https://metacpan.org/dist/XS-Parse-Keyword"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/P/PE/PEVANS/XS-Parse-Keyword-0.51.tar.gz"
    sha256: "9dcfdf4ca357caa6557c04bf6e215c1ef4784d5711ab246c5400b49863a3f61b"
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
    "perl-extutils-cchecker"
    "perl-file-sharedir"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-xs-parse-keyword`:
    ## Prints the module search path of XS::Parse::Keyword and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-xs-parse-keyword",
        tool = pbtModuleBuild,
        moduleDeps = ["perl-file-sharedir"],
        buildModuleDeps = ["perl-module-build", "perl-extutils-cchecker"],
        runTests = readConfigurable[bool]("package.perlXsParseKeywordSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"
    "perl-file-sharedir"

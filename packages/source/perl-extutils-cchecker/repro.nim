## ExtUtils::CChecker, which probes the C compiler from a `Build.PL`.
## XS::Parse::Keyword needs it to configure. Its tests compile small C
## programs, so the build declares the C compiler.
##
## * Source: https://cpan.metacpan.org/authors/id/P/PE/PEVANS/ExtUtils-CChecker-0.12.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author PEVANS); the bytes downloaded here hash
##   the same.
## * Build: Module::Build through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.ExtUtilsCChecker` (0.11, tests on). Spack
##   has no recipe. 0.12 is upstream's latest.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlExtutilsCcheckerSource:
  versions:
    "0.12":
      sourceRevision = "0.12"
      sourceUrl = "https://cpan.metacpan.org/authors/id/P/PE/PEVANS/ExtUtils-CChecker-0.12.tar.gz"
      sourceRepository = "https://metacpan.org/dist/ExtUtils-CChecker"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/P/PE/PEVANS/ExtUtils-CChecker-0.12.tar.gz"
    sha256: "8b87d145337dec1ee754d30871d0b105c180ad4c92c7dc0c7fadd76cec8c57d3"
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

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-extutils-cchecker`:
    ## Prints the module search path of ExtUtils::CChecker and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-extutils-cchecker",
        tool = pbtModuleBuild,
        buildModuleDeps = ["perl-module-build"],
        runTests = readConfigurable[bool]("package.perlExtutilsCcheckerSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

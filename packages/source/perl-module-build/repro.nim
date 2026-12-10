## Module::Build, the `Build.PL` build system Perl dropped from its core
## library in 5.22. po4a and the XS::Parse::Keyword family configure with it.
## It is built through its `Makefile.PL`, as in Nixpkgs.
##
## * Source: https://cpan.metacpan.org/authors/id/L/LE/LEONT/Module-Build-0.4234.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author LEONT); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.ModuleBuild` (0.4234: built through
##   `Makefile.PL`, tests on); Spack `perl-module-build` (0.4234, no
##   variants).
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlModuleBuildSource:
  versions:
    "0.4234":
      sourceRevision = "0.4234"
      sourceUrl = "https://cpan.metacpan.org/authors/id/L/LE/LEONT/Module-Build-0.4234.tar.gz"
      sourceRepository = "https://github.com/Perl-Toolchain-Gang/Module-Build"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/L/LE/LEONT/Module-Build-0.4234.tar.gz"
    sha256: "66aeac6127418be5e471ead3744648c766bd01482825c5b66652675f2bc86a8f"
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

  executable `perl-module-build`:
    ## Prints the module search path of Module::Build and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-module-build",
        runTests = readConfigurable[bool]("package.perlModuleBuildSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

## File::ShareDir, which finds the data files a Perl distribution
## installed. XML::Parser 2.48 and later read their encoding maps through it,
## and XS::Parse::Keyword finds its C headers with it.
##
## * Source: https://cpan.metacpan.org/authors/id/R/RE/REHSACK/File-ShareDir-1.118.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author REHSACK); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.FileShareDir` (1.118: propagates
##   ClassInspector, builds with FileShareDirInstall, tests on); Spack
##   `perl-file-sharedir` (1.118: perl-class-inspector at run time,
##   perl-file-sharedir-install to build).
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlFileSharedirSource:
  versions:
    "1.118":
      sourceRevision = "1.118"
      sourceUrl = "https://cpan.metacpan.org/authors/id/R/RE/REHSACK/File-ShareDir-1.118.tar.gz"
      sourceRepository = "https://github.com/perl5-utils/File-ShareDir"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/R/RE/REHSACK/File-ShareDir-1.118.tar.gz"
    sha256: "3bb2a20ba35df958dc0a4f2306fc05d903d8b8c4de3c8beefce17739d281c958"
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
    "perl-file-sharedir-install"
    "perl-class-inspector"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-file-sharedir`:
    ## Prints the module search path of File::ShareDir and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-file-sharedir",
        moduleDeps = ["perl-class-inspector"],
        buildModuleDeps = ["perl-file-sharedir-install"],
        runTests = readConfigurable[bool]("package.perlFileSharedirSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"
    "perl-class-inspector"

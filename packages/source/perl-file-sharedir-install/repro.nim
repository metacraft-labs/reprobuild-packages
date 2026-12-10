## File::ShareDir::Install, which lets a `Makefile.PL` install a
## distribution's shared data files. XML::Parser and File::ShareDir need it to
## configure.
##
## * Source: https://cpan.metacpan.org/authors/id/E/ET/ETHER/File-ShareDir-Install-0.14.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author ETHER); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.FileShareDirInstall` (0.14: no inputs,
##   tests on); Spack `perl-file-sharedir-install` (0.14, no variants).
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlFileSharedirInstallSource:
  versions:
    "0.14":
      sourceRevision = "0.14"
      sourceUrl = "https://cpan.metacpan.org/authors/id/E/ET/ETHER/File-ShareDir-Install-0.14.tar.gz"
      sourceRepository = "https://github.com/Perl-Toolchain-Gang/File-ShareDir-Install"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/E/ET/ETHER/File-ShareDir-Install-0.14.tar.gz"
    sha256: "8f9533b198f2d4a9a5288cbc7d224f7679ad05a7a8573745599789428bc5aea0"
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

  executable `perl-file-sharedir-install`:
    ## Prints the module search path of File::ShareDir::Install and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-file-sharedir-install",
        runTests = readConfigurable[bool]("package.perlFileSharedirInstallSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

## YAML::Tiny, a pure-Perl reader and writer for the YAML subset that
## configuration files use. po4a's AsciiDoc, Text and Yaml formats read YAML
## through it.
##
## * Source: https://cpan.metacpan.org/authors/id/E/ET/ETHER/YAML-Tiny-1.77.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author ETHER); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.YAMLTiny` (1.74: no inputs, no patches,
##   tests on) and Spack `perl-yaml-tiny` (1.74, no variants). 1.77 is newer
##   than both; it fixes a regular expression with pathological backtracking.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlYamlTinySource:
  versions:
    "1.77":
      sourceRevision = "1.77"
      sourceUrl = "https://cpan.metacpan.org/authors/id/E/ET/ETHER/YAML-Tiny-1.77.tar.gz"
      sourceRepository = "https://github.com/Perl-Toolchain-Gang/YAML-Tiny"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/E/ET/ETHER/YAML-Tiny-1.77.tar.gz"
    sha256: "be2be7de3eacc14a384958ea43a23366985447a5a47c5b4294c452771df1f7a3"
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

  executable `perl-yaml-tiny`:
    ## Prints the module search path of YAML::Tiny and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-yaml-tiny",
        runTests = readConfigurable[bool]("package.perlYamlTinySource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"

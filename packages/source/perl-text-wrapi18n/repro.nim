## Text::WrapI18N, a line wrapper that measures multibyte and wide
## characters. po4a wraps its warnings with it.
##
## The module runs `/usr/bin/locale charmap` by absolute path to find the
## character map; the recipe makes it run the `locale` found on `PATH`, as
## Nixpkgs points it at its own `locale`.
##
## * Source: https://cpan.metacpan.org/authors/id/K/KU/KUBOTA/Text-WrapI18N-0.06.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author KUBOTA); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.TextWrapI18N` (0.06: propagates
##   TextCharWidth, replaces the hard-coded `/usr/bin/locale`, tests on).
##   Spack has no recipe.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlTextWrapi18nSource:
  versions:
    "0.06":
      sourceRevision = "0.06"
      sourceUrl = "https://cpan.metacpan.org/authors/id/K/KU/KUBOTA/Text-WrapI18N-0.06.tar.gz"
      sourceRepository = "https://metacpan.org/dist/Text-WrapI18N"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/K/KU/KUBOTA/Text-WrapI18N-0.06.tar.gz"
    sha256: "4bd29a17f0c2c792d12c1005b3c276f2ab0fae39c00859ae1741d7941846a488"
    extractStrip: 1

  nativeBuildDeps:
    "perl >=5.40"
    "make"
    "sed"
    "sh"
    "mkdir"
    "rm"
    "find"
    "cat"
    "chmod"
    "mv"
    "cp"
    "perl-text-charwidth"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-text-wrapi18n`:
    ## Prints the module search path of Text::WrapI18N and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-text-wrapi18n",
        moduleDeps = ["perl-text-charwidth"],
        prepareCommands = ["sed -i 's|/usr/bin/locale|locale|' WrapI18N.pm"],
        runTests = readConfigurable[bool]("package.perlTextWrapi18nSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"
    "perl-text-charwidth"

## Unicode::LineBreak and Unicode::GCString, the UAX #14 line
## breaking and grapheme cluster algorithms. po4a's AsciiDoc, Text and VimHelp
## formats need them.
##
## The distribution bundles the sombok C library (2.4.0, Unicode 8.0.0) and
## builds it as a static archive. `--with-bundled-sombok` always uses that copy
## and `--disable-libthai` leaves out the optional Thai word breaking, so the
## build never depends on what pkg-config finds on the host. Nixpkgs gets the
## same result implicitly (it provides neither a system sombok nor libthai).
##
## * Source: https://cpan.metacpan.org/authors/id/N/NE/NEZUMI/Unicode-LineBreak-2019.001.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author NEZUMI); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * XS: compiled against the `perl` that builds it; run it with that
##   `perl` (the catalog's 5.40).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.UnicodeLineBreak` (2019.001: propagates
##   MIMECharset, no sombok or libthai input, tests on). Spack has no recipe.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl
import ../perl_module_support

package perlUnicodeLinebreakSource:
  versions:
    "2019.001":
      sourceRevision = "2019.001"
      sourceUrl = "https://cpan.metacpan.org/authors/id/N/NE/NEZUMI/Unicode-LineBreak-2019.001.tar.gz"
      sourceRepository = "https://github.com/hatukanezumi/Unicode-LineBreak"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/N/NE/NEZUMI/Unicode-LineBreak-2019.001.tar.gz"
    sha256: "486762e4cacddcc77b13989f979a029f84630b8175e7fef17989e157d4b6318a"
    extractStrip: 1

  nativeBuildDeps:
    "perl >=5.40"
    "make"
    "gcc >=11"
    "sh"
    "mkdir"
    "rm"
    "find"
    "cat"
    "chmod"
    "mv"
    "cp"
    "perl-mime-charset"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-unicode-linebreak`:
    ## Prints the module search path of Unicode::LineBreak and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-unicode-linebreak",
        moduleDeps = ["perl-mime-charset"],
        configureArgs = ["--with-bundled-sombok", "--disable-libthai"],
        runTests = readConfigurable[bool]("package.perlUnicodeLinebreakSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"
    "perl-mime-charset"

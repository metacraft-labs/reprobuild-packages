## XML::Parser, the Perl binding of the expat XML parser. intltool
## requires it at configure time and at run time (`intltool-merge`,
## `intltool-extract`), so every GTK-era application that still configures
## with intltool depends on it.
##
## Expat comes from the catalog's `expat` library. When the engine names its
## prefix (`DEP_EXPAT_PREFIX`), the recipe passes it as `EXPATLIBPATH` and
## `EXPATINCPATH`, the same flags Nixpkgs and Spack pass, puts its library
## directory on `LD_LIBRARY_PATH` for the probe (as Spack does) and adds it to
## the runpath of `Expat.so` through `LDDLFLAGS`, so the module loads without
## `LD_LIBRARY_PATH`; otherwise `Makefile.PL` finds expat through pkg-config
## or the compiler's search path.
## `Makefile.PL` compiles and runs an expat probe and writes no `Makefile` when
## it fails, which the shared configure step turns into an error.
##
## * Source: https://cpan.metacpan.org/authors/id/T/TO/TODDR/XML-Parser-2.61.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author TODDR); the bytes downloaded here hash
##   the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
## * XS: compiled against the `perl` that builds it; run it with that
##   `perl` (the catalog's 5.40).
## * Prior art, read at nixpkgs 61edfbc17ddeb6bf11cc8f64c6fb29fde7d4487f and Spack
##   spack-packages 852af93548689ecc6a27fe971c923e68eb613e81:
##   Nixpkgs `perlPackages.XMLParser` (2.46, `EXPATLIBPATH` /
##   `EXPATINCPATH` from expat, tests on; its patch that skips the expat probe
##   for cross builds targets the 2.46 `Makefile.PL` and is not needed for a
##   native build) and Spack `perl-xml-parser` (2.59: expat, File::ShareDir
##   from 2.55, `EXPATLIBPATH` / `EXPATINCPATH`, the expat library directory
##   on `LD_LIBRARY_PATH` for the probe). 2.61 is newer than both; since 2.48
##   the encoding maps are installed through File::ShareDir.
## * Verification: not built. The engine's path mode cannot hand this
##   sandbox the catalog `expat` library, so the recipe's steps were run by
##   hand against the catalog `expat` build output instead: 745 tests pass and
##   the module parses a document without `LD_LIBRARY_PATH`.

import repro_project_dsl
import ../perl_module_support

const PerlXmlParserEnvironment =
  "REPRO_PERL_LDDLFLAGS=\"$(perl -MConfig -e 'print $Config{lddlflags}')\"; " &
  "if [ -n \"${DEP_EXPAT_PREFIX:-}\" ]; then " &
  "export EXPATLIBPATH=\"$DEP_EXPAT_PREFIX/lib\" EXPATINCPATH=\"$DEP_EXPAT_PREFIX/include\" " &
  "LD_LIBRARY_PATH=\"$DEP_EXPAT_PREFIX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"; " &
  "REPRO_PERL_LDDLFLAGS=\"$REPRO_PERL_LDDLFLAGS -Wl,-rpath,$DEP_EXPAT_PREFIX/lib\"; fi; "

const PerlXmlParserConfigureArgs = ["LDDLFLAGS=\"$REPRO_PERL_LDDLFLAGS\""]

package perlXmlParserSource:
  versions:
    "2.61":
      sourceRevision = "2.61"
      sourceUrl = "https://cpan.metacpan.org/authors/id/T/TO/TODDR/XML-Parser-2.61.tar.gz"
      sourceRepository = "https://github.com/cpan-authors/XML-Parser"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/T/TO/TODDR/XML-Parser-2.61.tar.gz"
    sha256: "d9ff14ec95b1437c28e98767a5999d294f5e37f07447b72c0932d30ab1e74311"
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
    "perl-file-sharedir-install"
    "perl-file-sharedir"

  buildDeps:
    "expat >=2.6"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-xml-parser`:
    ## Prints the module search path of XML::Parser and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-xml-parser",
        moduleDeps = ["perl-file-sharedir"],
        buildModuleDeps = ["perl-file-sharedir-install"],
        configureArgs = PerlXmlParserConfigureArgs,
        environment = PerlXmlParserEnvironment,
        runTests = readConfigurable[bool]("package.perlXmlParserSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "dirname"
    "perl-file-sharedir"

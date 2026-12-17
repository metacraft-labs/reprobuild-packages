## The Template Toolkit (`Template`), a template processing system for
## Perl. Freecell Solver generates its preset tables from templates with
## it.
##
## * Source: https://cpan.metacpan.org/authors/id/T/TO/TODDR/Template-Toolkit-3.106.tar.gz
## * sha256: from upstream's published checksums (the signed CPAN
##   `CHECKSUMS` file of author TODDR, whose PAUSE signature
##   verifies); the bytes downloaded here hash the same.
## * Build: ExtUtils::MakeMaker through `perl_module_support`; the
##   distribution's tests run unless `runTests` is off (Nixpkgs `doCheck`).
##   `PERL` and `FULLPERL` name the `perl` found on `PATH`, as Nixpkgs
##   does, so that `make`, `make test` and `make install` run the same
##   `perl` as `Makefile.PL` (the catalog's `perl` is a wrapper that sets
##   its library paths).
##   The stash, which looks up template variables, is the pure-Perl one
##   (`TT_XS_ENABLE=n TT_XS_DEFAULT=n`) where Nixpkgs and Spack build the
##   XS one: an XS module has to be compiled against the `perl` that will
##   load it, and the catalog's `perl` records its build-time `/usr`
##   layout, where its headers are not during a build. The pure-Perl stash
##   gives the same results. `TT_ACCEPT=y TT_QUIET=y` answer the
##   configuration prompts with these settings (Spack's arguments).
## * Prior art, read at nixpkgs 806979de5e2db0e1edf5515a9dafbaaf23842fcf and
##   spack-packages 8dae3aff7ae3aef11a43261096832aa5ea7f602d:
##   Nixpkgs `perlPackages.TemplateToolkit` (3.106, propagating AppConfig;
##   it also adds CGI and Test::LeakTrace because it sets
##   `AUTOMATED_TESTING`) and Spack `perl-template-toolkit` (3.101,
##   `TT_QUIET=y TT_ACCEPT=y`). Both build the XS stash; see Build.
## * Verification: built with `repro build` (path-provisioned tools) against
##   the catalog's `perl` 5.40.0, itself built from source.
##   `packages/source/perl-moo/tests/verify_composed_perl.py` then composed
##   `/usr` from the catalog's `perl`, `libxcrypt` and these modules, mounted
##   it over `/usr` in a private mount namespace, and ran `perl -MMoo
##   -MPath::Tiny -MTemplate -e1` and a program using a Moo role and modifier,
##   Path::Tiny and a Template expansion, with every module loaded from
##   `/usr/lib/perl5`; without `PERL5LIB` the same `perl` did not find Moo.
##   The contract tests check the fetch, the dependencies and the build
##   actions.

import repro_project_dsl
import ../perl_module_support

package perlTemplateToolkitSource:
  versions:
    "3.106":
      sourceRevision = "3.106"
      sourceUrl = "https://cpan.metacpan.org/authors/id/T/TO/TODDR/Template-Toolkit-3.106.tar.gz"
      sourceRepository = "https://github.com/abw/Template2"

  fetch:
    url: "https://cpan.metacpan.org/authors/id/T/TO/TODDR/Template-Toolkit-3.106.tar.gz"
    sha256: "c7474050be80201f1fb55f0a569b9c0ab6c1c3f0cebbd7e601bda9b4046eec85"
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
    # The dependencies' commands resolve their own path.
    "readlink"
    "perl-appconfig"

  config:
    ## Run the distribution's test suite after the build (Nixpkgs `doCheck`).
    runTests: bool = true

  executable `perl-template-toolkit`:
    ## Prints the module search path of the Template Toolkit and its run-time
    ## dependencies, for `PERL5LIB`.
    build:
      perlDistribution("perl-template-toolkit",
        moduleDeps = ["perl-appconfig"],
        configureArgs = [
          "PERL=\"$(command -v perl)\"",
          "FULLPERL=\"$(command -v perl)\"",
          "TT_ACCEPT=y",
          "TT_QUIET=y",
          "TT_XS_ENABLE=n",
          "TT_XS_DEFAULT=n"],
        runTests = readConfigurable[bool]("package.perlTemplateToolkitSource.runTests"))

  runtimeDeps:
    "perl >=5.40"
    "sh"
    "cat"
    "readlink"
    "perl-appconfig"

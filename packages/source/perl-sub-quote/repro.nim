## perl-sub-quote -- Sub-Quote 2.006009, which provides Sub::Quote and
## Sub::Defer, the code generation Moo's accessors and constructors use,
## published as a module tree for `perl-with-modules`.
##
## The recipe publishes the distribution's pure-Perl `lib/` tree with
## `packages/source/perl_module_tree.nim`, whose header says why it copies
## rather than running `Makefile.PL`. 2.006009 is upstream's newest
## release; Moo needs 2.006006 or later.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/perl-sub-quote` (PATH tool profile) published
## the tree that `perl-sub-quote` prints, and the `perl-with-modules` assembled
## from it loads Sub::Quote and Sub::Defer 2.006009 from its own library.
##
## Digest: the SHA-256 is the one the author's `CHECKSUMS` file on CPAN
## (`authors/id/H/HA/HAARG/CHECKSUMS`) and metacpan's release record give.
## The bytes downloaded from `cpan.metacpan.org` hash to it. The PGP
## signature on `CHECKSUMS` was not checked.
##
## Run-time requirements (`META.json`): Scalar::Util, in Perl 5.40.0's
## core. Sub::Util, which it recommends for naming generated subroutines,
## is in the core too.
##
## Prior art: Nixpkgs `perlPackages.SubQuote` and Spack `perl-sub-quote`
## (`pkgs/top-level/perl-packages.nix`, read at nixpkgs
## 52b65942f98289713f78f55a5c07b160c53c3fb4;
## `repos/spack_repo/builtin/packages/perl_sub_quote/package.py`,
## spack-packages a3731131727fcdd7d2df21d5f87c4205d1546ff0) pin 2.006008
## and build it with `perl Makefile.PL && make install`, with no options.
## Spack adds Scalar::List::Utils as a package of its own; the core's
## serves here. Nixpkgs runs the test suite with Test::Fatal.

import repro_project_dsl

import ../perl_module_tree

const
  PerlSubQuoteVersion* = "2.006009"
  PerlSubQuoteSourceUrl* =
    "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Sub-Quote-2.006009.tar.gz"
  PerlSubQuoteSourceHash* =
    "967282d54d2d51b198c67935594f93e4dea3e54d1e5bced158c94e29be868a4b"
  PerlSubQuoteSourceRepository* = "https://github.com/moose/Sub-Quote"
  PerlSubQuoteEntryModules* = ["Sub/Quote.pm", "Sub/Defer.pm"]

package perlSubQuoteSource:
  versions:
    "2.006009":
      sourceRevision = "v2.006009"
      sourceUrl = PerlSubQuoteSourceUrl
      sourceRepository = PerlSubQuoteSourceRepository

  fetch:
    url: PerlSubQuoteSourceUrl
    sha256: PerlSubQuoteSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "find"
    "rm"
    "mkdir"
    "cp"
    "chmod"

  buildDeps:
    discard

  executable `perl-sub-quote`:
    ## Prints the directory that holds `Sub/Quote.pm` and `Sub/Defer.pm`.
    build:
      perlModuleTree("perl-sub-quote", PerlSubQuoteEntryModules)

  runtimeDeps:
    discard

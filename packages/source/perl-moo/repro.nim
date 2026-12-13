## perl-moo -- Moo 2.005005, the minimal Moose-compatible object system for
## Perl, published as a module tree for `perl-with-modules`.
##
## freecell-solver's CMake step stops unless `perl -MMoo` loads, and its
## code generators are Moo classes. The recipe publishes the distribution's
## pure-Perl `lib/` tree with `packages/source/perl_module_tree.nim`, whose
## header says why it copies rather than running `Makefile.PL`;
## `perl-with-modules` copies the tree into its interpreter's library.
##
## Built in the cloud sandbox (V2): `repro build packages/source/perl-moo`
## (PATH tool profile; Class-Method-Modifiers, Role-Tiny and Sub-Quote from
## their catalog source recipes) published the tree that `perl-moo` prints, and
## the `perl-with-modules` assembled from it loads Moo 2.005005 from its own
## library.
##
## Digest: the SHA-256 is the one the author's `CHECKSUMS` file on CPAN
## (`authors/id/H/HA/HAARG/CHECKSUMS`) and metacpan's release record give,
## and Nixpkgs and Spack pin the same. The bytes downloaded from
## `cpan.metacpan.org` hash to it. The PGP signature on `CHECKSUMS` was not
## checked.
##
## Run-time requirements (`META.json`): Class::Method::Modifiers 1.10,
## Role::Tiny 2.002003, and Sub::Quote and Sub::Defer 2.006006 (both in the
## Sub-Quote distribution) are the `runtimeDeps:`. Carp, Exporter and
## Scalar::Util are in Perl 5.40.0's core. Moo loads Class::XSAccessor, an
## XS accelerator it recommends, only when it is installed; it is not part
## of the set, so accessors are generated in Perl.
##
## Prior art: Nixpkgs `perlPackages.Moo` 2.005005
## (`pkgs/top-level/perl-packages.nix`, read at nixpkgs
## 52b65942f98289713f78f55a5c07b160c53c3fb4) and Spack `perl-moo` 2.005005
## (`repos/spack_repo/builtin/packages/perl_moo/package.py`, spack-packages
## a3731131727fcdd7d2df21d5f87c4205d1546ff0) build it with
## `perl Makefile.PL && make install` and take no options. Nixpkgs also
## propagates Module::Runtime, which Moo 2.005005 no longer requires, and
## Spack adds dual-life core modules (Carp, Exporter::Tiny,
## Scalar::List::Utils) as packages of their own; Perl 5.40.0's core
## versions satisfy every requirement here. Nixpkgs runs the test suite
## with Test::Fatal; Spack runs it only under `--test`.

import repro_project_dsl

import ../perl_module_tree

const
  PerlMooVersion* = "2.005005"
  PerlMooSourceUrl* =
    "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Moo-2.005005.tar.gz"
  PerlMooSourceHash* =
    "fb5a2952649faed07373f220b78004a9c6aba387739133740c1770e9b1f4b108"
  PerlMooSourceRepository* = "https://github.com/moose/Moo"
  PerlMooEntryModules* = ["Moo.pm", "Moo/Role.pm"]
  PerlMooRuntimeDeps* = [
    "perl-class-method-modifiers",
    "perl-role-tiny",
    "perl-sub-quote",
  ]

package perlMooSource:
  versions:
    "2.005005":
      sourceRevision = "v2.005005"
      sourceUrl = PerlMooSourceUrl
      sourceRepository = PerlMooSourceRepository

  fetch:
    url: PerlMooSourceUrl
    sha256: PerlMooSourceHash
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

  executable `perl-moo`:
    ## Prints the directory that holds `Moo.pm`.
    build:
      perlModuleTree("perl-moo", PerlMooEntryModules)

  runtimeDeps:
    "perl-class-method-modifiers"
    "perl-role-tiny"
    "perl-sub-quote"

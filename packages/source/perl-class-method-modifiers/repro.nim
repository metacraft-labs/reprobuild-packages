## perl-class-method-modifiers -- Class::Method::Modifiers 2.15, the
## `before`, `after` and `around` method modifiers, published as a module
## tree for `perl-with-modules`.
##
## Moo and Role::Tiny install their method modifiers through it. The recipe
## publishes the distribution's pure-Perl `lib/` tree with
## `packages/source/perl_module_tree.nim`, whose header says why it copies
## rather than running `Makefile.PL`.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/perl-class-method-modifiers` (PATH tool
## profile) published the tree that `perl-class-method-modifiers` prints, and
## the `perl-with-modules` assembled from it loads Class::Method::Modifiers
## 2.15 from its own library.
##
## Digest: the SHA-256 is the one the author's `CHECKSUMS` file on CPAN
## (`authors/id/E/ET/ETHER/CHECKSUMS`) and metacpan's release record give,
## and Nixpkgs and Spack pin the same. The bytes downloaded from
## `cpan.metacpan.org` hash to it. The PGP signature on `CHECKSUMS` was not
## checked.
##
## Run-time requirements (`META.json`): B, base, Carp, Exporter, strict and
## warnings, all in Perl 5.40.0's core, so the recipe has no
## `runtimeDeps:`.
##
## Prior art: Nixpkgs `perlPackages.ClassMethodModifiers` 2.15
## (`pkgs/top-level/perl-packages.nix`, read at nixpkgs
## 52b65942f98289713f78f55a5c07b160c53c3fb4) and Spack
## `perl-class-method-modifiers` 2.15
## (`repos/spack_repo/builtin/packages/perl_class_method_modifiers/package.py`,
## spack-packages a3731131727fcdd7d2df21d5f87c4205d1546ff0) build it with
## `perl Makefile.PL && make install` and take no options. Spack adds Carp
## and Exporter::Tiny as packages of their own; the core's Carp and
## Exporter serve here. Nixpkgs runs the test suite with Test::Fatal and
## Test::Needs; Spack runs it only under `--test`.

import repro_project_dsl

import ../perl_module_tree

const
  PerlClassMethodModifiersVersion* = "2.15"
  PerlClassMethodModifiersSourceUrl* =
    "https://cpan.metacpan.org/authors/id/E/ET/ETHER/" &
    "Class-Method-Modifiers-2.15.tar.gz"
  PerlClassMethodModifiersSourceHash* =
    "65cd85bfe475d066e9186f7a8cc636070985b30b0ebb1cde8681cf062c2e15fc"
  PerlClassMethodModifiersSourceRepository* =
    "https://github.com/moose/Class-Method-Modifiers"
  PerlClassMethodModifiersEntryModules* = ["Class/Method/Modifiers.pm"]

package perlClassMethodModifiersSource:
  versions:
    "2.15":
      sourceRevision = "v2.15"
      sourceUrl = PerlClassMethodModifiersSourceUrl
      sourceRepository = PerlClassMethodModifiersSourceRepository

  fetch:
    url: PerlClassMethodModifiersSourceUrl
    sha256: PerlClassMethodModifiersSourceHash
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

  executable `perl-class-method-modifiers`:
    ## Prints the directory that holds `Class/Method/Modifiers.pm`.
    build:
      perlModuleTree("perl-class-method-modifiers",
        PerlClassMethodModifiersEntryModules)

  runtimeDeps:
    discard

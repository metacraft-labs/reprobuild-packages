## perl-role-tiny -- Role::Tiny 2.002005, the roles that Moo::Role builds
## on, published as a module tree for `perl-with-modules`.
##
## The recipe publishes the distribution's pure-Perl `lib/` tree with
## `packages/source/perl_module_tree.nim`, whose header says why it copies
## rather than running `Makefile.PL`. 2.002005 is upstream's newest
## release; Moo needs 2.002003 or later.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/perl-role-tiny` (PATH tool profile) published
## the tree that `perl-role-tiny` prints, and the `perl-with-modules` assembled
## from it loads Role::Tiny 2.002005 from its own library.
##
## Digest: the SHA-256 is the one the author's `CHECKSUMS` file on CPAN
## (`authors/id/H/HA/HAARG/CHECKSUMS`) and metacpan's release record give.
## The bytes downloaded from `cpan.metacpan.org` hash to it. The PGP
## signature on `CHECKSUMS` was not checked.
##
## Run-time requirements (`META.json`): Exporter, in Perl 5.40.0's core.
## Role::Tiny recommends Class::Method::Modifiers for method modifiers in
## roles; Moo requires it, and `perl-with-modules` carries it, but this
## recipe does not declare it, as upstream does not.
##
## Prior art: Nixpkgs `perlPackages.RoleTiny` and Spack `perl-role-tiny`
## (`pkgs/top-level/perl-packages.nix`, read at nixpkgs
## 52b65942f98289713f78f55a5c07b160c53c3fb4;
## `repos/spack_repo/builtin/packages/perl_role_tiny/package.py`,
## spack-packages a3731131727fcdd7d2df21d5f87c4205d1546ff0) pin 2.002004
## and build it with `perl Makefile.PL && make install`, with no options.
## Spack adds Exporter::Tiny as a package of its own; the core's Exporter
## serves here.

import repro_project_dsl

import ../perl_module_tree

const
  PerlRoleTinyVersion* = "2.002005"
  PerlRoleTinySourceUrl* =
    "https://cpan.metacpan.org/authors/id/H/HA/HAARG/Role-Tiny-2.002005.tar.gz"
  PerlRoleTinySourceHash* =
    "4618ec524618c104dc28a8cc86af129a00cad282aea7f4c75060ba05d4c8f4d7"
  PerlRoleTinySourceRepository* = "https://github.com/moose/Role-Tiny"
  PerlRoleTinyEntryModules* = ["Role/Tiny.pm", "Role/Tiny/With.pm"]

package perlRoleTinySource:
  versions:
    "2.002005":
      sourceRevision = "v2.002005"
      sourceUrl = PerlRoleTinySourceUrl
      sourceRepository = PerlRoleTinySourceRepository

  fetch:
    url: PerlRoleTinySourceUrl
    sha256: PerlRoleTinySourceHash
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

  executable `perl-role-tiny`:
    ## Prints the directory that holds `Role/Tiny.pm`.
    build:
      perlModuleTree("perl-role-tiny", PerlRoleTinyEntryModules)

  runtimeDeps:
    discard

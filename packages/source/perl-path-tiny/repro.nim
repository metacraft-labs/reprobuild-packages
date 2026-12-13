## perl-path-tiny -- Path::Tiny 0.150, file path utilities, published as a
## module tree for `perl-with-modules`.
##
## The Perl scripts that freecell-solver and black-hole-solver run while
## they configure and build read and write their generated sources through
## Path::Tiny. The recipe publishes the distribution's pure-Perl `lib/` tree
## with `packages/source/perl_module_tree.nim`, whose header says why it
## copies rather than running `Makefile.PL`. 0.150 is upstream's newest
## release. Upstream licenses it under Apache-2.0.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/perl-path-tiny` (PATH tool profile) published
## the tree that `perl-path-tiny` prints, and the `perl-with-modules` assembled
## from it loads Path::Tiny 0.150 from its own library.
##
## Digest: the SHA-256 is the one the author's `CHECKSUMS` file on CPAN
## (`authors/id/D/DA/DAGOLDEN/CHECKSUMS`) and metacpan's release record
## give. The bytes downloaded from `cpan.metacpan.org` hash to it. The PGP
## signature on `CHECKSUMS` was not checked.
##
## Run-time requirements (`META.json`): every one is in Perl 5.40.0's core,
## at or above the version asked (File::Path 2.07, File::Temp 0.19,
## Digest::SHA 5.45, Exporter 5.57, ...), so the recipe has no
## `runtimeDeps:`. Path::Tiny uses Unicode::UTF8 (which it recommends) and
## PerlIO::utf8_strict, XS modules for faster UTF-8 I/O, only when they are
## installed. Neither is part of the set, so Path::Tiny reads and writes
## UTF-8 through the core's Encode.
##
## Prior art: Nixpkgs `perlPackages.PathTiny` 0.144
## (`pkgs/top-level/perl-packages.nix`, read at nixpkgs
## 52b65942f98289713f78f55a5c07b160c53c3fb4) builds it with
## `perl Makefile.PL && make install`, does not run its tests, and lowers
## the File::Spec version 0.144 asks for; 0.150 asks for 0.86, which every
## Perl the catalog builds has, so no such change is made here. Spack
## `perl-path-tiny` 0.146
## (`repos/spack_repo/builtin/packages/perl_path_tiny/package.py`,
## spack-packages a3731131727fcdd7d2df21d5f87c4205d1546ff0) builds it the
## same way. Neither takes options.

import repro_project_dsl

import ../perl_module_tree

const
  PerlPathTinyVersion* = "0.150"
  PerlPathTinySourceUrl* =
    "https://cpan.metacpan.org/authors/id/D/DA/DAGOLDEN/Path-Tiny-0.150.tar.gz"
  PerlPathTinySourceHash* =
    "ff20713d1a14d257af9c78209001f40dc177e4b9d1496115cbd8726d577946c7"
  PerlPathTinySourceRepository* = "https://github.com/dagolden/Path-Tiny"
  PerlPathTinyEntryModules* = ["Path/Tiny.pm"]

package perlPathTinySource:
  versions:
    "0.150":
      sourceRevision = "release-0.150"
      sourceUrl = PerlPathTinySourceUrl
      sourceRepository = PerlPathTinySourceRepository

  fetch:
    url: PerlPathTinySourceUrl
    sha256: PerlPathTinySourceHash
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

  executable `perl-path-tiny`:
    ## Prints the directory that holds `Path/Tiny.pm`.
    build:
      perlModuleTree("perl-path-tiny", PerlPathTinyEntryModules)

  runtimeDeps:
    discard

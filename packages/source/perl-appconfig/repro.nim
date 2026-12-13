## perl-appconfig -- AppConfig 1.71, the configuration-file and
## command-line reader that Template Toolkit uses, published as a module
## tree for `perl-with-modules`.
##
## The recipe publishes the distribution's pure-Perl `lib/` tree with
## `packages/source/perl_module_tree.nim`, whose header says why it copies
## rather than running `Makefile.PL`. 1.71 is upstream's newest release;
## Template Toolkit needs 1.56 or later. Upstream's repository has no tag
## for 1.71 (its newest is `v1.69`), so the revision names the CPAN
## release.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/perl-appconfig` (PATH tool profile) published
## the tree that `perl-appconfig` prints, and the `perl-with-modules` assembled
## from it loads AppConfig 1.71 from its own library.
##
## Digest: the SHA-256 is the one the author's `CHECKSUMS` file on CPAN
## (`authors/id/N/NE/NEILB/CHECKSUMS`) and metacpan's release record give,
## and Nixpkgs and Spack pin the same. The bytes downloaded from
## `cpan.metacpan.org` hash to it. The PGP signature on `CHECKSUMS` was not
## checked.
##
## Run-time requirements (`META.json`): none outside Perl 5.40.0's core.
##
## Prior art: Nixpkgs `perlPackages.AppConfig` 1.71
## (`pkgs/top-level/perl-packages.nix`, read at nixpkgs
## 52b65942f98289713f78f55a5c07b160c53c3fb4) and Spack `perl-appconfig`
## 1.71 (`repos/spack_repo/builtin/packages/perl_appconfig/package.py`,
## spack-packages a3731131727fcdd7d2df21d5f87c4205d1546ff0) build it with
## `perl Makefile.PL && make install` and take no options. Nixpkgs runs the
## test suite with Test::Pod.

import repro_project_dsl

import ../perl_module_tree

const
  PerlAppConfigVersion* = "1.71"
  PerlAppConfigSourceUrl* =
    "https://cpan.metacpan.org/authors/id/N/NE/NEILB/AppConfig-1.71.tar.gz"
  PerlAppConfigSourceHash* =
    "1177027025ecb09ee64d9f9f255615c04db5e14f7536c344af632032eb887b0f"
  PerlAppConfigSourceRepository* = "https://github.com/neilb/AppConfig"
  PerlAppConfigEntryModules* = ["AppConfig.pm", "AppConfig/State.pm"]

package perlAppConfigSource:
  versions:
    "1.71":
      sourceRevision = "1.71"
      sourceUrl = PerlAppConfigSourceUrl
      sourceRepository = PerlAppConfigSourceRepository

  fetch:
    url: PerlAppConfigSourceUrl
    sha256: PerlAppConfigSourceHash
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

  executable `perl-appconfig`:
    ## Prints the directory that holds `AppConfig.pm`.
    build:
      perlModuleTree("perl-appconfig", PerlAppConfigEntryModules)

  runtimeDeps:
    discard

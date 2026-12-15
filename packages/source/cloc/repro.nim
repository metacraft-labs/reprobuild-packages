## cloc — from-source realization of the `cloc` package.
##
## Source: `cloc-2.12.pl`, the single-file script upstream attaches to the
## v2.12 release. Releases after 2.08 ship no source tarball; this file is
## the repository's top-level `cloc` at the v2.12 tag, byte for byte. It embeds the two
## non-core modules it needs (Regexp::Common 2017060201 and Algorithm::Diff
## 1.1902) and loads them from a temporary directory when they are not
## installed, so the only runtime requirement is Perl itself. The SHA-256
## below was computed over the file downloaded from the release URL;
## upstream publishes no checksum for it.
##
## Upstream's NEWS calls 2.12 a security release: counting a maliciously
## crafted archive (zip, tar, rpm, whl, gem, ...) with an earlier version can
## lead to remote code execution.
##
## Status: built with the engine on x86_64 Linux (`repro build
## packages/source/cloc`); the installed script reports 2.12 and counts a
## small C and Python tree with only Perl on PATH.
##
## Prior art: Spack's `cloc/package.py` installs this same top-level script
## and depends on Perl only; this recipe does the same (without Spack's
## shebang rewrite: the script starts `#!/usr/bin/env perl`). Nixpkgs builds
## the stripped packager variant under `Unix/` instead, with the CPAN modules
## AlgorithmDiff, ParallelForkManager and RegexpCommon on a wrapped
## `PERL5LIB`, and generates the man page with `pod2man`. Neither has
## configuration options. Without Parallel::ForkManager, `--processes` is
## unavailable; everything else works with a core Perl.

import repro_project_dsl

const
  ClocVersion* = "2.12"
  ClocUrl* = "https://github.com/AlDanial/cloc/releases/download/v" &
    ClocVersion & "/cloc-" & ClocVersion & ".pl"
  ClocSha256* =
    "621592d34f835ef178115a1643f15ebc8e73ec1d47b5484c46376fc15b78f03e"

package clocSource:

  versions:
    "2.12":
      sourceRevision = "v2.12"
      sourceUrl = "https://github.com/AlDanial/cloc/releases/download/v2.12/cloc-2.12.pl"
      sourceRepository = "https://github.com/AlDanial/cloc"

  fetch:
    url: "https://github.com/AlDanial/cloc/releases/download/v2.12/cloc-2.12.pl"
    sha256: "621592d34f835ef178115a1643f15ebc8e73ec1d47b5484c46376fc15b78f03e"
    dataFile: true

  nativeBuildDeps:
    # `perl -c` checks that the installed script compiles.
    "perl >=5.10"

  executable cloc:
    build:
      shell "mkdir -p $out/bin"
      shell "cp $extracted/source $out/bin/cloc"
      shell "chmod 0755 $out/bin/cloc"
      shell "perl -c $out/bin/cloc"

  runtimeDeps:
    "perl >=5.10"

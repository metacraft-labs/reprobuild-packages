## `cowsay` and `cowthink` built from the upstream cowsay-org 3.8.4 release.
##
## cowsay-org/cowsay is the maintained continuation of Tony Monroe's cowsay.
## Both commands are one Perl script (`cowthink` is a symlink that switches
## the script into thought-bubble mode through `$0`) plus the cow files under
## `share/cowsay/cows`. Nothing is compiled.
##
## ## Source and digest
##
## Upstream publishes tags only: no release assets, checksums or signatures.
## The source is the GitHub archive of tag `v3.8.4` (commit 027c9268). The
## fetch reads the copy Fedora keeps in its lookaside cache, which is
## addressed by the file's SHA-512 and is never pruned. The SHA-256 below is
## of bytes downloaded from that URL for this recipe. They are the GitHub
## tag archive: Homebrew records the same SHA-256 for
## `archive/refs/tags/v3.8.4.tar.gz`, and the uncompressed tar is
## byte-identical to `git archive --prefix=cowsay-3.8.4/ v3.8.4`.
##
## Built in the cloud sandbox (V2).
##
## ## Build
##
## Upstream's Makefile has no configure step and nothing to build (`make`
## prints that `all` is a no-op). `make install prefix=/usr` installs the
## script, the `cowthink` symlink, both man pages, the cow files and the
## empty `site-cows` and `cowpath.d` directories. The script finds its cows
## relative to its own resolved location and keeps `#!/usr/bin/env perl`,
## so the install is relocatable without rewriting it.
##
## Nixpkgs (`pkgs/by-name/co/cowsay`) installs the same release the same
## way (`makeFlags = [ "prefix=$out" ]`, Perl as the only input) and then
## wraps the script to add its store path to `COWPATH`; that wrapper exists
## only because a Nix store path is absolute, so it is not mirrored here.
## Neither Nixpkgs nor Spack exposes a build option for cowsay.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CowsayVersion* = "3.8.4"
  CowsayTag* = "v" & CowsayVersion
  CowsayRepository* = "https://github.com/cowsay-org/cowsay"
  CowsayUpstreamArchiveUrl* =
    CowsayRepository & "/archive/refs/tags/" & CowsayTag & ".tar.gz"
    ## The archive the fetched bytes are a copy of.
  CowsaySourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/rpms/cowsay/" &
      "cowsay-3.8.4.tar.gz/sha512/" &
      "58e6a28e3205a3dd50c899c207b58592c43f8485dc44d3dc8de41bc480ec6d7e" &
      "5a14e74769c8bb983d401004dce99f040c7a095839056861b7aa6aae71e08bb7/" &
      "cowsay-3.8.4.tar.gz"
  CowsaySourceSha256* =
    "c15bc10712835d3a9bcda780dc9453362567bf48d1185905dc7ef2334d79aadd"
  CowsayMakeVars* = [
    "prefix=/usr",
  ]
  CowsayNativeBuildDeps* = [
    "make",
    "install-file",
    "ln",
  ]
  CowsayRuntimeDeps* = [
    "perl",
  ]

package cowsaySource:
  versions:
    "3.8.4":
      sourceRevision = CowsayTag
      sourceUrl = CowsaySourceUrl
      sourceRepository = CowsayRepository

  fetch:
    url: CowsaySourceUrl
    sha256: CowsaySourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## Drives upstream's Makefile; only its `install` target does anything.
    "make"
    ## `install -c` / `install -d` place the script, man pages and cows.
    "install-file"
    ## `ln -s` creates the `cowthink` and `cowthink.1` symlinks.
    "ln"

  config:
    discard

  executable cowsay:
    ## The Perl script, run through `#!/usr/bin/env perl`.
    discard

  executable cowthink:
    ## The same script under the name that selects thought bubbles.
    discard

  build:
    setCurrentOwningPackageOverride("cowsaySource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @CowsayMakeVars,
        skipConfigure = true)
      discard pkg.executable("cowsay")
      discard pkg.executable("cowthink")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Any Perl 5: every module the script loads (Cwd, File::Basename,
    ## File::Find, Getopt::Std, Text::Tabs, Text::Wrap) is core.
    "perl"

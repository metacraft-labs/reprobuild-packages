## `rsnapshot` from source: the rsync snapshot tool, two Perl scripts.
##
## rsnapshot (rsnapshot/rsnapshot) keeps rotating, hard-linked snapshots of
## local or remote directories by driving `rsync` (and `ssh` for remote
## sources). It is written in Perl; nothing is compiled.
##
## Status: built in the cloud sandbox (V2). `repro build
## --tool-provisioning=path`, with Perl 5.42.0 and rsync 3.5.2, built it in
## 2 minutes (2026-12-10); `rsnapshot --version` printed `rsnapshot 1.5.1`,
## both manual pages carry the date 2025-01-27, and two `alpha` runs of a
## temporary configuration passed `configtest`, copied a directory
## identically and hard-linked its unchanged file between the snapshots.
##
## ## What the version pins
##
## 1.5.1, upstream's newest release (tag `1.5.1`, commit
## 367a49cda9d428c27a50641d99734c7b790f2cc1, 2025-01-27). The source is the
## release tarball, which ships a generated `configure`, so no autoconf or
## automake runs. (Upstream's `configure.ac` takes the version from
## `git describe`, so regenerating it from the tarball would lose it.)
##
## ## What the build does
##
## The autotools convention: `configure`, `make`, `make install`. All the
## work is in `configure`, which writes the two programs from
## `rsnapshot-program.pl` and `rsnapshot-diff.pl`, and the sample
## configuration from `rsnapshot.conf.default.in`, substituting the paths of
## the programs it finds:
##
## - `perl` becomes the `#!` line of both programs.
## - `rsync` is required (configure stops without it) and becomes the
##   sample configuration's active `cmd_rsync` line.
## - `rm` and `logger` become its active `cmd_rm` and `cmd_logger` lines,
##   and `cp`, `du` and `ssh` its commented-out `cmd_cp`, `cmd_du` and
##   `cmd_ssh` lines. Each one not found becomes a placeholder path;
##   `logger` (util-linux) is not declared, so a sample configuration
##   copied as it is fails `rsnapshot configtest` until `cmd_logger` is
##   edited or removed.
##
## `--sysconfdir=/etc`, as nixpkgs configures it, makes `/etc/rsnapshot.conf`
## the configuration the programs read by default, rather than one under the
## installation prefix. `make` only renders the two manual pages with
## `pod2man`, which comes with `perl`; `SOURCE_DATE_EPOCH`, set to the tag
## commit's time, fixes the date they carry, which would otherwise be the
## build's. Installed: `bin/rsnapshot`, `bin/rsnapshot-diff`, their manual
## pages and `etc/rsnapshot.conf.default`.
##
## ## Where the source digest comes from
##
## Upstream's release publishes a Sigstore bundle for the tarball
## (`rsnapshot-1.5.1.tar.gz.sigstore.json`, made by its `publish.yml`
## workflow for tag `1.5.1`); `RsnapshotSourceSha256` is the SHA-256 that
## bundle records. The SHA-256 of the tarball downloaded from the release
## (2026-12-10) is the same, as are the hashes Homebrew and nixpkgs pin for
## this URL.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/rs/rsnapshot/package.nix` at
## 9191d4455f789bd4cfb54cf629f44ab75a88dd60 (1.5.1, the same tarball and
## hash) configures with `--sysconfdir=/etc --prefix=/` and installs with
## `DESTDIR`; the recipe passes the same `--sysconfdir` and keeps the
## catalog's `/usr` prefix. nixpkgs applies no patches (its `patchPhase`
## rewrites a `/usr/bin/pod2man` that 1.5.1 no longer contains). It
## propagates `perl`, `openssh`, `rsync` and `logger`; the recipe's run-time
## dependencies are the two the programs cannot work without, `perl` and
## `rsync`, since `ssh` serves only remote sources and `logger` only syslog
## reporting. nixpkgs exposes no option to mirror. Spack has no `rsnapshot`
## package (spack-packages e5b03c0c3eaf569a37532123279fefe079da17aa).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RsnapshotVersion* = "1.5.1"
  RsnapshotSourceUrl* =
    "https://github.com/rsnapshot/rsnapshot/releases/download/" &
    RsnapshotVersion & "/rsnapshot-" & RsnapshotVersion & ".tar.gz"
  RsnapshotSourceSha256* =
    "8f6af8046ee6b0293b26389d08cb6950c7f7ddfffc1f74eefcb087bd49d44f62"
  RsnapshotConfigureOptions*: seq[string] = @["--sysconfdir=/etc"]
  RsnapshotSourceDateEpoch* = "1737941447"
    ## 2025-01-27T01:30:47Z, the time of the commit tag `1.5.1` points at.

package rsnapshotSource:
  versions:
    "1.5.1":
      sourceRevision = RsnapshotVersion
      sourceUrl = RsnapshotSourceUrl
      sourceRepository = "https://github.com/rsnapshot/rsnapshot.git"

  fetch:
    url: RsnapshotSourceUrl
    sha256: RsnapshotSourceSha256
    # The tarball's single top directory is `rsnapshot-1.5.1/`.
    extractStrip: 1

  nativeBuildDeps:
    # configure requires both and writes their paths into the programs and
    # the sample configuration; `make` runs `pod2man`, which comes with
    # perl. The floor is the programs' own `require 5.012000`.
    "perl >=5.12"
    "rsync"
    "make"
    # What configure itself runs, and the `cp` and `rm` it records.
    "coreutils"
    "sed"
    "awk"

  config:
    discard

  executable rsnapshot:
    discard

  executable `rsnapshot-diff`:
    discard

  build:
    setCurrentOwningPackageOverride("rsnapshotSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = RsnapshotConfigureOptions,
        extraEnv = @[("SOURCE_DATE_EPOCH", RsnapshotSourceDateEpoch)])
      discard pkg.executable("rsnapshot")
      discard pkg.executable("rsnapshot-diff")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The interpreter of both programs, and the copier rsnapshot drives.
    "perl >=5.12"
    "rsync"

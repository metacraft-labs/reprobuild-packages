## git-secret 0.5.0 from source -- git-secret, which keeps files in a git
## repository encrypted with the GnuPG keys of the people allowed to read
## them, run as `git secret` (public identity `git-secret`,
## `packages/interfaces/git-secret`).
##
## Source: the `v0.5.0` tag of https://github.com/sobolevn/git-secret, the
## latest release (2022), an annotated tag on commit
## `83e1e282f64367c5950dcb46ff39175b8abd1baa`. Upstream's release uploads no
## source asset or checksum (its release job uploads only distribution
## packages), so the archive is GitHub's generated archive of the tag,
## https://github.com/sobolevn/git-secret/archive/refs/tags/v0.5.0.tar.gz.
## The SHA-256 is the one Debian's `git-secret_0.5.0-1.dsc` lists for its
## source archive of that release,
## https://snapshot.debian.org/archive/debian/20220917T224346Z/pool/main/g/git-secret/git-secret_0.5.0.orig.tar.gz;
## both files, downloaded on 2026-12-10, are the same 854 497 bytes and hash
## to it, and the `git-secret-0.5.0/` tree is identical, file for file, to
## `git archive` of the tag's commit.
##
## Build: the `git-secret` script is generated, not committed: `make build`
## concatenates `src/version.sh`, `src/_utils/*.sh`, `src/commands/*.sh` and
## `src/main.sh`. It runs with `LC_ALL=C` because the shell glob orders the
## parts by the locale's collation, which otherwise changes the script's
## bytes. `make install` (upstream's `utils/install.sh`) copies the script
## and the committed man pages (13 in section 1, `git-secret.7`); the
## prefix is not written into anything, so it installs straight into
## `$out`. The man pages keep the mode they had in the source tree, so they
## are set to 0644. `git secret --version` prints `0.5.0`.
##
## Prior art: Nixpkgs (`pkgs/by-name/gi/git-secret`) packages an untagged
## commit, `fdc5e755b34569b0ad3d84a85e611afbb86c4db5` (2024-12-09, which
## prints `0.5.1-alpha1`), builds with `make`, installs the script and the
## man pages, and wraps it with a `PATH` of git, gnupg and gawk. This recipe
## takes the release tag instead, and declares its runtime tools as
## `runtimeDeps:` rather than wrapping. Nixpkgs has no build options for it;
## Spack has no git-secret package.
##
## Runtime: bash, git, gpg (gnupg 1.4 to 2.x, or `SECRETS_GPG_COMMAND`), GNU
## awk, and coreutils, sed and grep; `git secret changes` also runs `diff`.
## The script runs awk under both names: `awk` for a few field splits, and
## `gawk` for the gpg version check, every read and edit of its file
## database and the `tell`/`whoknows` key listing (which needs `gensub`).
## All but gpg and diff are `runtimeDeps:`, `awk` and `gawk` each by its
## command name. In path mode `gawk` is that command on `PATH`; from source
## it is an executable named `gawk` in the `gawk` recipe's install, which
## today publishes only `awk`. The catalog's `gnupg` declares no
## realization yet, and a host `PATH` has no command of that name, so gpg
## comes from the host, as does diff.
##
## Licence: MIT. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  GitSecretVersion* = "0.5.0"
  GitSecretCommit* = "83e1e282f64367c5950dcb46ff39175b8abd1baa"
  GitSecretRepository* = "https://github.com/sobolevn/git-secret.git"
  GitSecretArchiveUrl* =
    "https://github.com/sobolevn/git-secret/archive/refs/tags/v0.5.0.tar.gz"
  GitSecretArchiveSha256* =
    "1cba04a59c8109389079b479c1bf5719b595e799680e10d35ce9aa091cb752af"

const GitSecretBuildCommand* = "LC_ALL=C make build"
  ## The parts are joined in the C locale's glob order.

const GitSecretInstallCommand* =
  "make install PREFIX= DESTDIR=$out" &
  " && chmod 0644 $out/share/man/man1/*.1 $out/share/man/man7/git-secret.7"

package gitSecretSource:
  versions:
    "0.5.0":
      sourceRevision = GitSecretCommit
      sourceUrl = GitSecretArchiveUrl
      sourceRepository = GitSecretRepository

  fetch:
    url: GitSecretArchiveUrl
    sha256: GitSecretArchiveSha256
    # The release tarball wraps its tree in `git-secret-0.5.0/`.
    extractStrip: 1

  nativeBuildDeps:
    ## `sh` selects the from-source-custom convention. The Makefile runs
    ## its recipes with bash; the build uses cat, chmod and sync, and
    ## `utils/install.sh` mkdir, cp, dirname, head, readlink, find and
    ## xargs (findutils, beside find).
    "sh"
    "bash"
    "make"
    "coreutils"
    "find"

  executable `git-secret`:
    build:
      shell GitSecretBuildCommand
      shell GitSecretInstallCommand

  runtimeDeps:
    "bash"
    "git"
    "awk"
    "gawk"
    "coreutils"
    "sed"
    "grep"

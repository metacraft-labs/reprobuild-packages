## Contract test for the from-source git-secret recipe: the release archive
## it pins, the locale-independent build, and the tools the build and the
## generated script need.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "git-secret source recipe":
  test "fetches upstream's archive of the v0.5.0 tag at its digest":
    let spec = registeredFetchSpec("gitSecretSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/sobolevn/git-secret/archive/refs/tags/v0.5.0.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "1cba04a59c8109389079b479c1bf5719b595e799680e10d35ce9aa091cb752af"
    # The tarball wraps its tree in `git-secret-0.5.0/`.
    check spec.extractStrip == 1

  test "versions block records the release":
    let vs = registeredVersions("gitSecretSource")
    check vs.len == 1
    check vs[0].version == "0.5.0"
    # The commit the annotated `v0.5.0` tag points at.
    check vs[0].sourceRevision == "83e1e282f64367c5950dcb46ff39175b8abd1baa"
    check vs[0].sourceUrl == GitSecretArchiveUrl
    check vs[0].sourceRepository == "https://github.com/sobolevn/git-secret.git"

  test "one git-secret executable":
    let arts = registeredArtifacts("gitSecretSource")
    check arts.len == 1
    check arts[0].artifactName == "git-secret"
    check arts[0].kind == dakExecutable

  test "generates the script in the C locale, then installs it":
    let rows = registeredShellActions("gitSecretSource")
    check rows.len == 2
    check rows[0].command == "LC_ALL=C make build"
    check rows[1].command == GitSecretInstallCommand
    check rows[1].command.startsWith("make install PREFIX= DESTDIR=$out")
    check "chmod 0644 $out/share/man/man1/*.1" in rows[1].command

  test "declares the build tools and the script's runtime tools":
    let native = registeredNativeBuildDeps("gitSecretSource")
    for tool in ["sh", "bash", "make", "coreutils", "find"]:
      check tool in native
    check registeredBuildDeps("gitSecretSource").len == 0
    let runtime = registeredRuntimeDeps("gitSecretSource")
    # gpg is the host's: the catalog's `gnupg` has no realization yet.
    # The script calls GNU awk by both names, `awk` and `gawk`.
    check runtime ==
      @["bash", "git", "awk", "gawk", "coreutils", "sed", "grep"]
    check "gnupg" notin runtime

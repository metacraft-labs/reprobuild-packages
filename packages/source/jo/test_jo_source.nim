## The `jo` from-source recipe.
##
## jo is a small autotools C program, so what these cases guard is that it
## stays one: the whole build comes out of the one pinned release tarball,
## whose generated `configure` and prebuilt `jo.1` mean no autotools
## regeneration and no `pandoc`, and nothing beyond libc and libm is linked.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "joSource dependency contract":
  test "pins the upstream 1.9 release source distribution":
    let versions = registeredVersions("joSource")
    check versions.len == 1
    check versions[0].version == JoVersion
    check versions[0].sourceRevision == "1.9"
    check versions[0].sourceUrl == JoSourceUrl
    check versions[0].sourceRepository == "https://github.com/jpmens/jo.git"

    let fetch = registeredFetchSpec("joSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://github.com/jpmens/jo/releases/download/1.9/jo-1.9.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "0195cd6f2a41103c21544e99cd9517b0bce2d2dc8cde31a34867977f8a19c79f"
    # One `jo-1.9/` directory wraps the tree; without the strip `configure`
    # would land a level too deep.
    check fetch.extractStrip == 1

  test "uses the release asset, not a tag archive":
    # The tag archive has no `configure` and no `jo.1`; a URL under
    # `/archive/` would silently need autoreconf and pandoc.
    check JoSourceUrl.contains("/releases/download/")
    check not JoSourceUrl.contains("/archive/")

  test "exports jo and declares its hermetic action tools":
    let artifacts = registeredArtifacts("joSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "joSource"
    check artifacts[0].artifactName == "jo"
    check artifacts[0].kind == dakExecutable

    let nativeDeps = registeredNativeBuildDeps("joSource")
    for tool in [
      "gcc", "make", "sh", "rm", "mkdir", "curl", "mv", "sha256sum",
      "tar", "find", "sed", "grep", "cmp", "diff", "awk", "cp",
      "chmod", "patchelf",
    ]:
      check nativeDeps.anyIt(it.startsWith(tool))

  test "needs neither autotools regeneration nor pandoc":
    # A `pandoc`, `autoconf` or `automake` here would mean the recipe had
    # moved to the git tag, where the generated files and the man page do
    # not exist.
    let nativeDeps = registeredNativeBuildDeps("joSource")
    for absent in ["pandoc", "autoconf", "automake", "autoreconf",
                   "libtool", "pkg-config", "pkgconf"]:
      check not nativeDeps.anyIt(it.startsWith(absent))

  test "links no library beyond libc and libm":
    # Upstream bundles its JSON and base64 code; a declared library here
    # would be a dependency this recipe has not pinned.
    check registeredBuildDeps("joSource").len == 0
    check registeredRuntimeDeps("joSource").len == 0

## The Elvish from-source recipe: the tagged commit it archives, the Go
## shape it uses, the `buildVariant` option, and agreement with the
## interface's release archives.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/elvish/repro as elvishInterface

suite "elvish source recipe":
  test "pins Debian's copy of the release by Debian's published digest":
    let spec = registeredFetchSpec("elvishSource")
    check spec.kind == dfkTarball
    check spec.url == "https://deb.debian.org/debian/pool/main/e/elvish/" &
      "elvish_0.21.0.orig.tar.gz"
    check spec.hashHex ==
      "d5c4ab93d1b26929a3fdaf0688efab4b30f33e33a8c467f48cd3af7588b9626a"
    check spec.hashAlg == dshaSha256
    # `go_package` downloads with curl and untars; a git source would never
    # be fetched.
    check spec.gitRevision.len == 0
    check spec.extractStrip == 1
    # The tag's commit stays recorded as what the tarball's tree is.
    check ElvishCommit.len == 40

  test "records the release tag":
    let vs = registeredVersions("elvishSource")
    check vs.len == 1
    check vs[0].version == "0.21.0"
    check vs[0].sourceRevision == "v0.21.0"

  test "publishes the single elvish command":
    let arts = registeredArtifacts("elvishSource")
    check arts.len == 1
    check arts[0].packageName == "elvishSource"
    check arts[0].artifactName == "elvish"
    check arts[0].kind == dakExecutable

  test "declares go, and no C compiler or other build driver":
    let deps = registeredNativeBuildDeps("elvishSource")
    check "go >=1.21" in deps
    for dep in deps:
      # cgo is off: a C compiler here would be an undeclared dependency.
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
      # The from-source-go convention declines a competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    check registeredBuildDeps("elvishSource").len == 0

  test "no variant by default, so -version reports the plain release":
    check ElvishBuildVariantConfigKey in registeredConfigKeys()
    check elvishBuildVariantRequested() == ""
    check elvishLdflags(elvishBuildVariantRequested()) == ""

  test "a variant is stamped into buildinfo.BuildVariant":
    check elvishLdflags("repro1") ==
      "-X src.elv.sh/pkg/buildinfo.BuildVariant=repro1"
    setConfigurable[string](ElvishBuildVariantConfigKey, "repro1")
    try:
      check elvishLdflags(elvishBuildVariantRequested()).endsWith("=repro1")
    finally:
      resetConfigurable(ElvishBuildVariantConfigKey)

  test "refuses upstream's reserved variant and shell metacharacters":
    expect ValueError:
      discard elvishLdflags("official")
    expect ValueError:
      discard elvishLdflags("a b")
    expect ValueError:
      discard elvishLdflags("x'y")

  test "realizes the same version the release archives pin":
    check repro.ElvishVersion == elvishInterface.ElvishVersion
    check registeredVersions("elvishSource")[0].version ==
      elvishInterface.ElvishVersion

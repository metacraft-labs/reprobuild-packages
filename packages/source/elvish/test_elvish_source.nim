## The Elvish from-source recipe: the tagged commit it archives, the Go
## shape it uses, the `buildVariant` option, and agreement with the
## interface's release archives.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/elvish/repro as elvishInterface

suite "elvish source recipe":
  test "archives the commit tag v0.21.0 names":
    let spec = registeredFetchSpec("elvishSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/elves/elvish.git"
    check spec.gitRevision == "b22e1b921ec1edcd94035b980cec0db482451138"
    # A full commit id: the fetch then asks for exactly that object, so a
    # moved tag cannot change what is archived.
    check spec.gitRevision.len == 40
    check spec.hashHex == ElvishArchiveSha256
    check spec.hashAlg == dshaSha256
    # `git archive` output has no top-level directory to strip.
    check spec.extractStrip == 0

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
    # The git-archive fetch adds the tools it runs itself.
    check "git" in deps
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

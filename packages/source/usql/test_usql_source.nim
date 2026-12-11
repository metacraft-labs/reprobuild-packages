## The `usql` from-source recipe: the pinned release archive, upstream's release tags
## and version stamp, and the DuckDB driver left out by default.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

when defined(reproProviderMode):
  import std/os
  import repro_core

  proc emittedFetchSteps(packageName: string; buildProc: proc()): seq[string] =
    ## Every emitted action whose command checks a SHA-256: the source
    ## fetch. Returns each such action's arguments, joined.
    let projectRoot = currentSourcePath.parentDir
    let request = ProviderGraphRequest(kind: prkGraphInvocation,
      providerArtifactId: "test-provider",
      entryPointId: packageName & ".root",
      entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
      arguments: projectRoot, namespace: "project")
    let fragment = buildPackageFragment(PackageDef(packageName: packageName,
      sourceFile: projectRoot / "repro.nim"), request, buildProc,
      includeDefault = false)
    for node in fragment.nodes:
      if node.kind != gnkAction: continue
      let action = decodeBuildActionPayload(toBytes(node.payload))
      var joined = ""
      for arg in action.call.arguments:
        joined.add(arg.encodedValue)
        joined.add("\n")
      if "sha256sum -c" in joined:
        result.add(joined)

suite "usql source recipe":
  test "pins GitHub's archive of the release tag":
    let spec = registeredFetchSpec("usqlSource")
    # A tarball download: the cmake and go constructors fetch with curl
    # and have no git-source path.
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/xo/usql/archive/refs/tags/v0.21.6.tar.gz"
    check spec.url == UsqlArchiveUrl
    check spec.hashHex == UsqlArchiveSha256
    check spec.hashHex.len == 64
    # A GitHub tag archive wraps its tree in one `<repo>-<version>/`.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("usqlSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "usql"
    check artifacts[0].kind == dakExecutable

  test "builds the static cgo binary":
    # The zig declaration alone would pass without the flag that uses it.
    const recipeText = staticRead("repro.nim")
    check "\n        staticCgo = true)" in recipeText

  test "declares go and the zig toolchain of the static cgo build":
    let deps = registeredNativeBuildDeps("usqlSource")
    check "go >=1.26.1" in deps
    check "zig >=0.13 <0.14" in deps
    for dep in deps:
      # The from-source-go convention declines a competing driver.
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")

  test "stamps the release version the way upstream's build does":
    check "-X github.com/xo/usql/text.CommandVersion=0.21.6" in UsqlLdflags
    check "-X github.com/xo/usql/text.CommandName=usql" in UsqlLdflags

  test "keeps upstream's tags and drops the prebuilt DuckDB driver":
    check readConfigurable[bool](UsqlDuckdbDriverKey) == false
    let tags = usqlRequestedTags()
    for tag in UsqlReleaseTags:
      check tag in tags
    check "no_duckdb" in tags
    check "no_duckdb" notin usqlTags(duckdbDriver = true)

  when defined(reproProviderMode):
    test "the build downloads the pinned archive and checks its digest":
      # The emitted fetch step, not just the declared spec: a git source
      # declared to a constructor that only downloads would fail here.
      let steps = emittedFetchSteps("usqlSource", proc() = buildUsqlSourcePackage())
      check steps.len == 1
      if steps.len == 1:
        check ("curl" in steps[0])
        check (UsqlArchiveUrl in steps[0])
        check (UsqlArchiveSha256 in steps[0])

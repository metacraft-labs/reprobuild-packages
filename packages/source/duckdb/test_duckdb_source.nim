## The `duckdb` from-source recipe: the pinned release archive, the offline
## default, and the version stamp a release archive needs.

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

suite "duckdb source recipe":
  test "pins GitHub's archive of the release tag":
    let spec = registeredFetchSpec("duckdbSource")
    # A tarball download: the cmake and go constructors fetch with curl
    # and have no git-source path.
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/duckdb/duckdb/archive/refs/tags/v2.0.1.tar.gz"
    check spec.url == DuckdbArchiveUrl
    check spec.hashHex == DuckdbArchiveSha256
    check spec.hashHex.len == 64
    # A GitHub tag archive wraps its tree in one `<repo>-<version>/`.
    check spec.extractStrip == 1

  test "publishes the shell":
    let artifacts = registeredArtifacts("duckdbSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "duckdb"
    check artifacts[0].kind == dakExecutable

  test "declares the CMake toolchain":
    let deps = registeredNativeBuildDeps("duckdbSource")
    for tool in ["cmake >=3.14", "ninja >=1.10", "gcc >=11"]:
      check tool in deps
    # 2.0 vendors mbedtls; nothing in this build finds OpenSSL.
    for dep in deps:
      check not dep.startsWith("openssl")

  test "stamps the version and commit a release archive lacks":
    let vars = duckdbCacheVars()
    # Exactly `v<major>.<minor>.<patch>`: 2.0 rejects the
    # `v<version>-0-g<rev>` form and would leave the SOVERSION unset.
    check "OVERRIDE_GIT_DESCRIBE=v2.0.1" in vars
    check ("GIT_COMMIT_HASH=" & DuckdbCommit) in vars
    check "BUILD_UNITTESTS=OFF" in vars

  test "keeps DuckDB's clangd copy inside the recipe's scratch tree":
    # DuckDB writes `<build dir>/../../.cache/clangd`; from the default
    # `build/` that escaped to `packages/source/.cache`.
    let parts = DuckdbBuildDir.split('/')
    check parts.len >= 3
    check parts[0] == ".repro"
    check ".." notin parts
    # ... and the build uses it: the constant alone would pass without it.
    const recipeText = staticRead("repro.nim")
    check "buildDir = DuckdbBuildDir," in recipeText

  test "defaults to no network extension installs":
    check readConfigurable[bool](DuckdbExtensionLoadKey) == false
    check readConfigurable[bool](DuckdbAutocompleteKey) == true
    let vars = duckdbRequestedCacheVars()
    check "ENABLE_EXTENSION_LOAD=OFF" in vars
    check "DUCKDB_CAPABILITIES=none" in vars
    check "BUILD_EXTENSIONS=autocomplete" in vars

  test "the opt-in keeps the build directory out of the binary":
    let vars = duckdbCacheVars(extensionLoad = true)
    check "ENABLE_EXTENSION_LOAD=ON" in vars
    # Upstream's release capabilities; the default set would also bake the
    # build tree in as the local extension repository.
    check "DUCKDB_CAPABILITIES=httplib;loadable_extensions" in vars
    for v in vars:
      check "local_extension_repository" notin v

  when defined(reproProviderMode):
    test "the build downloads the pinned archive and checks its digest":
      # The emitted fetch step, not just the declared spec: a git source
      # declared to a constructor that only downloads would fail here.
      let steps = emittedFetchSteps("duckdbSource", proc() = buildDuckdbSourcePackage())
      check steps.len == 1
      if steps.len == 1:
        check ("curl" in steps[0])
        check (DuckdbArchiveUrl in steps[0])
        check (DuckdbArchiveSha256 in steps[0])

## The `dbmate` from-source recipe: the pinned release archive, and a cgo build with
## upstream's SQLite tags (without cgo, SQLite support silently drops out).

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

const CatalogLinuxGo = "1.26.10"
  ## The newest Linux Go release the catalog's `go` package carries.

func versionAtMost(a, b: string): bool =
  ## Dotted-number comparison: whether `a` <= `b`.
  let x = a.split('.')
  let y = b.split('.')
  for i in 0 ..< max(x.len, y.len):
    let u = (if i < x.len: parseInt(x[i]) else: 0)
    let v = (if i < y.len: parseInt(y[i]) else: 0)
    if u != v: return u < v
  true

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

suite "dbmate source recipe":
  test "pins GitHub's archive of the release tag":
    let spec = registeredFetchSpec("dbmateSource")
    # A tarball download: the cmake and go constructors fetch with curl
    # and have no git-source path.
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/amacneil/dbmate/archive/refs/tags/v2.35.1.tar.gz"
    check spec.url == DbmateArchiveUrl
    check spec.hashHex == DbmateArchiveSha256
    check spec.hashHex.len == 64
    # A GitHub tag archive wraps its tree in one `<repo>-<version>/`.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("dbmateSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "dbmate"
    check artifacts[0].kind == dakExecutable

  test "builds the static cgo binary":
    # The zig declaration alone would pass without the flag that uses it.
    const recipeText = staticRead("repro.nim")
    check "\n        staticCgo = true)" in recipeText

  test "declares go and the zig toolchain of the static cgo build":
    let deps = registeredNativeBuildDeps("dbmateSource")
    check "go >=1.26.6" in deps
    check "zig >=0.13 <0.14" in deps
    for dep in deps:
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")

  test "builds with upstream's SQLite tags":
    for tag in ["sqlite_omit_load_extension", "sqlite_fts5"]:
      check tag in DbmateTags
    # The version is a source constant; no ldflags variable stamps it.
    check "-X" notin DbmateLdflags

  test "pins a release the catalog's Go builds without switching toolchains":
    # Under GOTOOLCHAIN=auto a `toolchain` line newer than the Go that runs
    # the download makes it fetch that toolchain; the declared lower bound
    # must cover both go.mod lines, and the catalog's Go is 1.26.10.
    check versionAtMost(DbmateGoModGo, DbmateGoModToolchain)
    check versionAtMost(DbmateGoModToolchain, CatalogLinuxGo)
    check ("go >=" & DbmateGoModToolchain) in
      registeredNativeBuildDeps("dbmateSource")

  when defined(reproProviderMode):
    test "the build downloads the pinned archive and checks its digest":
      # The emitted fetch step, not just the declared spec: a git source
      # declared to a constructor that only downloads would fail here.
      let steps = emittedFetchSteps("dbmateSource", proc() = buildDbmateSourcePackage())
      check steps.len == 1
      if steps.len == 1:
        check ("curl" in steps[0])
        check (DbmateArchiveUrl in steps[0])
        check (DbmateArchiveSha256 in steps[0])

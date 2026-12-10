## The `litestream` from-source recipe: the pinned release archive, a pure-Go build of
## the one command, and upstream's version stamp.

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

suite "litestream source recipe":
  test "pins GitHub's archive of the release tag":
    let spec = registeredFetchSpec("litestreamSource")
    # A tarball download: the cmake and go constructors fetch with curl
    # and have no git-source path.
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/benbjohnson/litestream/archive/refs/tags/v0.5.18.tar.gz"
    check spec.url == LitestreamArchiveUrl
    check spec.hashHex == LitestreamArchiveSha256
    check spec.hashHex.len == 64
    # A GitHub tag archive wraps its tree in one `<repo>-<version>/`.
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("litestreamSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "litestream"
    check artifacts[0].kind == dakExecutable

  test "declares go, and no C compiler":
    # modernc.org/sqlite is pure Go; a C compiler here would be an
    # undeclared cgo dependency creeping in.
    let deps = registeredNativeBuildDeps("litestreamSource")
    check "go >=1.26.10" in deps
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("zig")
      check not dep.startsWith("cargo")
      check not dep.startsWith("cmake")

  test "stamps the release version the way upstream's build does":
    check "-X main.Version=0.5.18" in LitestreamLdflags

  test "pins a release the catalog's Go builds without switching toolchains":
    # Under GOTOOLCHAIN=auto a `toolchain` line newer than the Go that runs
    # the download makes it fetch that toolchain; the declared lower bound
    # must cover both go.mod lines, and the catalog's Go is 1.26.10.
    check versionAtMost(LitestreamGoModGo, LitestreamGoModToolchain)
    check versionAtMost(LitestreamGoModToolchain, CatalogLinuxGo)
    check ("go >=" & LitestreamGoModToolchain) in
      registeredNativeBuildDeps("litestreamSource")

  when defined(reproProviderMode):
    test "the build downloads the pinned archive and checks its digest":
      # The emitted fetch step, not just the declared spec: a git source
      # declared to a constructor that only downloads would fail here.
      let steps = emittedFetchSteps("litestreamSource", proc() = buildLitestreamSourcePackage())
      check steps.len == 1
      if steps.len == 1:
        check ("curl" in steps[0])
        check (LitestreamArchiveUrl in steps[0])
        check (LitestreamArchiveSha256 in steps[0])

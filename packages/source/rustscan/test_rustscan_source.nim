## The `rustscan` from-source recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/rustscan/repro as rustscanInterface

suite "rustscan interface":
  test "only the Nix route is declared":
    let hits = registeredPackages().filterIt(it.packageName == "rustscan")
    check hits.len == 1
    # Upstream's Linux asset nests a tar.gz inside a zip; no archive arm.
    check hits[0].tarballProvisioning.len == 0
    check hits[0].nixProvisioning.len == 1
    check hits[0].nixProvisioning[0].selector == "nixpkgs#rustscan"
    check hits[0].nixProvisioning[0].executablePath == "bin/rustscan"
    check hits[0].nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

suite "rustscan source recipe":
  test "fetches the rustscan crate and publishes the rustscan command":
    let spec = registeredFetchSpec("rustscanSource")
    check spec.url ==
      "https://static.crates.io/crates/rustscan/rustscan-2.4.1.crate"
    check spec.hashHex == RustscanCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("rustscanSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "rustscan"
    check artifacts[0].kind == dakExecutable

  test "pins upstream's latest release":
    check RustscanVersion == "2.4.1"

  test "records the commit the crate was cut from, not the tag":
    # The `2.4.1` tag's tree still says 2.3.0 in Cargo.toml; the crate is
    # the next commit's tree.
    let vs = registeredVersions("rustscanSource")
    check vs.len == 1
    check vs[0].version == RustscanVersion
    check vs[0].sourceRevision == "b1f008a9c987f7e879ccf74bdab5ecfea9e74fb9"
    check vs[0].sourceUrl == RustscanCrateUrl
    check vs[0].sourceRepository == "https://github.com/RustScan/RustScan.git"

  test "declares the C compiler ring needs, off Windows":
    let deps = registeredNativeBuildDeps("rustscanSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
    # ring ships its assembly pregenerated.
    for absent in ["nasm", "perl", "cmake", "clang", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))

  test "links no system library":
    check registeredBuildDeps("rustscanSource").len == 0

suite "rustscan vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    # 266 crates.io packages in the Cargo.lock rustscan 2.4.1 ships; the
    # lock's 267th entry is the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 266

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "rustscan"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "TLS is rustls on ring; no OpenSSL":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    check "ring" in names
    check "rustls" in names
    for absent in ["openssl-sys", "openssl-src", "native-tls", "aws-lc-sys"]:
      check absent notin names

when defined(reproProviderMode):
  import repro_core

  suite "rustscan build graph":
    proc dummyRequest(projectRoot: string): ProviderGraphRequest =
      ProviderGraphRequest(
        kind: prkGraphInvocation,
        providerArtifactId: "test-provider",
        entryPointId: "rustscanSource.root",
        entryPointBodyHash: "test-body",
        reason: girExplicitUserRequest,
        arguments: projectRoot,
        namespace: "project")

    proc extractActions(fragment: GraphFragment): seq[BuildActionDef] =
      for node in fragment.nodes:
        if node.kind == gnkAction:
          result.add(decodeBuildActionPayload(toBytes(node.payload)))

    test "the cargo edges may rewrite the source tree":
      # `build.rs` rewrites `src/generated.rs` and runs `cargo fmt --all`
      # in the package directory, during the compile and again during the
      # install; a read-only source root would fail both.
      let projectRoot = currentSourcePath.parentDir
      let pkg = PackageDef(
        packageName: "rustscanSource",
        sourceFile: projectRoot / "repro.nim",
        hasDevEnv: false,
        devEnvBodyHash: "",
        toolUses: @[])
      let fragment = buildPackageFragment(
        pkg,
        dummyRequest(projectRoot),
        proc() = buildRustscanSourcePackage(),
        includeDefault = false)
      var cargoEdges = 0
      for action in extractActions(fragment):
        if action.call.packageName == "cargo":
          inc cargoEdges
          check action.readOnlyRoots.len == 0
      check cargoEdges >= 2

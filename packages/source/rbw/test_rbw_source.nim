## The `rbw` from-source recipe: the crates.io archive of 1.15.0, two
## commands, rustls instead of OpenSSL, upstream's default `clipboard`
## feature as a configurable, and a refreshed lockfile applied before the
## build.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc versionParts(v: string): seq[int] =
  v.split('-')[0].split('.').mapIt(parseInt(it))

proc versionAtLeast(v, floor: string): bool =
  let a = versionParts(v)
  let b = versionParts(floor)
  for i in 0 ..< max(a.len, b.len):
    let x = (if i < a.len: a[i] else: 0)
    let y = (if i < b.len: b[i] else: 0)
    if x != y:
      return x > y
  true

proc cargoAction(subcommand: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "cargo" and
        action.call.subcommand == subcommand:
      return action
  raise newException(ValueError, "no cargo " & subcommand & " action")

proc passesNoDefaultFeatures(action: BuildActionDef): bool =
  for arg in action.call.arguments:
    if arg.name == "noDefaultFeatures":
      return arg.encodedValue == "true"
  false

proc actionById(id: string): BuildActionDef =
  for action in registeredBuildActions():
    if action.id == id:
      return action
  raise newException(ValueError, "no action " & id)

suite "rbw source recipe":
  test "fetches the rbw 1.15.0 crate at the digest crates.io publishes":
    let spec = registeredFetchSpec("rbwSource")
    check spec.url == "https://static.crates.io/crates/rbw/rbw-1.15.0.crate"
    check spec.hashHex == RbwCrateSha256
    check spec.hashHex ==
      "898e7d86dbccf69ff93dead68d3d20aef9a4b2ac8d0ac12ceba5885c9a92e9b9"
    check spec.kind == dfkTarball
    # The crate wraps its tree in `rbw-1.15.0/`.
    check spec.extractStrip == 1

  test "records the upstream release in versions:":
    let vs = registeredVersions("rbwSource")
    check vs.len == 1
    check vs[0].version == RbwVersion
    check vs[0].sourceRevision == "1.15.0"
    check vs[0].sourceRepository == "https://github.com/doy/rbw.git"

  test "publishes the client and the agent":
    let artifacts = registeredArtifacts("rbwSource")
    check artifacts.len == 2
    check artifacts.mapIt(it.artifactName) == @["rbw", "rbw-agent"]
    for artifact in artifacts:
      check artifact.packageName == "rbwSource"
      check artifact.kind == dakExecutable

  test "declares the Rust toolchain the refreshed closure needs":
    let deps = registeredNativeBuildDeps("rbwSource")
    check deps.anyIt(it.startsWith("gcc"))
    check "git" in deps
    # rbw declares rust-version 1.82, but crates of the refreshed closure
    # (tokio 1.54.2, rmp 0.8.15, rmpv 1.3.1, base64ct 1.8.1, ...) declare
    # 1.85, and none declares more, so 1.85 is the floor.
    check "cargo >=1.85" in deps
    check "rustc >=1.85" in deps
    # rustls, not OpenSSL: nothing to link from a sibling recipe, and no
    # cross toolchain is named.
    check registeredBuildDeps("rbwSource").len == 0
    for absent in ["zig", "openssl", "perl", "cmake", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the agent's pinentry and the TLS roots are runtime dependencies":
    check registeredRuntimeDeps("rbwSource") == @["pinentry", "ca-certificates"]

  test "clipboard is upstream's default feature and on by default":
    check RbwClipboardConfigKey == "package.rbwSource.clipboard"
    check RbwClipboardConfigKey in registeredConfigKeys()
    check readConfigurable[bool](RbwClipboardConfigKey)
    check rbwClipboardRequested()

suite "rbw build actions":
  test "builds and installs with upstream's default features by default":
    resetBuildActionRegistry()
    let pkg = emitRbwSourceBuild(projectRoot = "")
    let build = cargoAction("build")
    let install = cargoAction("install")
    check build.id == pkg.compileEdge.id
    check install.id == pkg.installEdge.id
    check not passesNoDefaultFeatures(build)
    check not passesNoDefaultFeatures(install)

  test "clipboard off builds and installs with --no-default-features":
    setConfigurable[bool](RbwClipboardConfigKey, false)
    try:
      resetBuildActionRegistry()
      discard emitRbwSourceBuild(projectRoot = "")
      check passesNoDefaultFeatures(cargoAction("build"))
      check passesNoDefaultFeatures(cargoAction("install"))
    finally:
      resetConfigurable(RbwClipboardConfigKey)

  test "the lockfile refresh runs after the fetch and before the build":
    resetBuildActionRegistry()
    let root = "/work/rbw"
    let fetchStamp = root / ".repro/fetch/rbw.stamp"
    # Stands in for the fetch `cargo_package` emits in a provider run.
    discard buildAction(id = "cargo-fetch-rbwSource",
      call = inlineExecCall(@["true"], root), outputs = @[fetchStamp],
      cacheable = false)
    let pkg = emitRbwSourceBuild(projectRoot = root)
    let refresh = actionById(RbwLockRefreshActionId)
    check fetchStamp in refresh.inputs
    check root / RbwLockPatch in refresh.inputs
    check refresh.outputs == @[rbwLockRefreshStamp(root)]
    check not refresh.cacheable
    check rbwLockRefreshStamp(root) in actionById(pkg.compileEdge.id).inputs
    check rbwLockRefreshStamp(root) in actionById(pkg.installEdge.id).inputs

  test "the refresh applies the patch only to upstream's lockfile":
    let script = rbwLockRefreshScript("/work/rbw")
    check "cd \"/work/rbw/src\"" in script
    check "git apply -p1" in script
    check "/work/rbw/" & RbwLockPatch in script
    # Applied only when the lockfile is upstream's, and the result must be
    # the refreshed lockfile, or the step fails.
    check ("if [ \"$1\" = " & RbwUpstreamLockSha256 & " ]") in script
    check ("if [ \"$1\" != " & RbwRefreshedLockSha256 & " ]") in script
    check "exit 1" in script

  test "the refresh refuses to emit without the fetch it orders after":
    resetBuildActionRegistry()
    var message = ""
    try:
      discard emitRbwSourceBuild(projectRoot = "/work/rbw")
    except ValueError as e:
      message = e.msg
    check "nothing to order after" in message

suite "rbw vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"
  let patchPath = currentSourcePath.parentDir / RbwLockPatch

  test "every line parses and the count is the generated one":
    # Every package of the refreshed Cargo.lock except rbw itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 349

  test "every crate is a crates.io archive with a digest":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.name != "rbw"

  test "no crate appears twice":
    var seen: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-compiling crate is ring, and OpenSSL is not in the closure":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "ring" in names
    check "rustls" in names
    check "openssl-sys" notin names
    check "native-tls" notin names

  test "rustls and rustls-webpki are at or above the advisory fixes":
    # rustls 0.23.46 fixes RUSTSEC-2026-0346/-0348/-0349 (and includes
    # 0.23.45's fix for RUSTSEC-2026-0285); rustls-webpki 0.103.16 fixes
    # RUSTSEC-2026-0382 and includes the earlier RUSTSEC-2026-0098/-0099.
    var found: seq[string] = @[]
    for entry in parseVendorManifest(readFile(manifestPath)):
      case entry.name
      of "rustls":
        found.add(entry.name)
        check versionAtLeast(entry.version, "0.23.46")
      of "rustls-webpki":
        found.add(entry.name)
        check versionAtLeast(entry.version, "0.103.16")
      else: discard
    check found.sorted == @["rustls", "rustls-webpki"]

  test "the lockfile patch moves the TLS crates to the manifest's versions":
    let patch = readFile(patchPath)
    check patch.startsWith("--- a/Cargo.lock\n+++ b/Cargo.lock\n")
    let versions = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.name & " " & it.version)
    check "rustls 0.23.49" in versions
    check "rustls-webpki 0.103.17" in versions
    check "-version = \"0.23.35\"\n+version = \"0.23.49\"" in patch
    check "-version = \"0.103.8\"\n+version = \"0.103.17\"" in patch

  test "the version floor check refuses older releases":
    check versionAtLeast("0.23.46", "0.23.46")
    check versionAtLeast("0.23.49", "0.23.46")
    check not versionAtLeast("0.23.35", "0.23.46")
    check not versionAtLeast("0.103.8", "0.103.16")
    check versionAtLeast("0.103.17", "0.103.16")

## The `rbw` from-source recipe: the crates.io archive of 1.15.0, two
## commands, rustls instead of OpenSSL, and upstream's default `clipboard`
## feature as a configurable.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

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

  test "declares the Rust toolchain and the C compiler ring and rustc use":
    let deps = registeredNativeBuildDeps("rbwSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    # The MSRV is 1.82; a range above it would refuse toolchains the crate
    # accepts.
    check "cargo >=1.82" in deps
    check "rustc >=1.82" in deps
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

suite "rbw vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the generated one":
    # Every package of the crate's Cargo.lock except rbw itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 341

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

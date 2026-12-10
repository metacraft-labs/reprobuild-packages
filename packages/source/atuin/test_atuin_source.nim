## The `atuin` from-source recipe: the crates.io pin, the feature set it
## mirrors from nixpkgs, the toolchain it declares and the vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "atuin source recipe":
  test "pins the crates.io release by the registry's checksum":
    let spec = registeredFetchSpec("atuinSource")
    check spec.url ==
      "https://static.crates.io/crates/atuin/atuin-18.27.0.crate"
    check spec.hashHex == AtuinCrateSha256
    check spec.hashHex ==
      "47cf84b918a59c0564b15acd7ef047ff4527df89b00149e2cd13be40f360fe8d"
    check spec.extractStrip == 1
    check AtuinVersion == "18.27.0"

  test "publishes the single command":
    let artifacts = registeredArtifacts("atuinSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "atuinSource"
    check artifacts[0].artifactName == "atuin"
    check artifacts[0].kind == dakExecutable

  test "builds the feature set it documents":
    check AtuinFeatures == @["ai", "client", "daemon", "pty-proxy", "sync"]

  test "declares the Rust toolchain its manifest requires":
    let deps = registeredNativeBuildDeps("atuinSource")
    check "cargo >=1.95" in deps
    check "rustc >=1.95" in deps
    # rustc links through `cc` from PATH, and the bundled SQLite and zstd are C.
    check deps.anyIt(it.startsWith("gcc"))
    # The from-source-cargo convention declines a recipe that also names a
    # competing driver.
    for absent in ["go", "cmake", "meson", "protobuf", "protoc", "nasm"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))

  test "leaves out the network update check":
    check "check-update" notin AtuinFeatures
    # Not a feature of the published crate (cargo refuses it).
    check "clipboard" notin AtuinFeatures

  test "links the sibling OpenSSL statically, never the vendored one":
    check "openssl >=3.0" in registeredBuildDeps("atuinSource")
    let env = atuinEnv("/prefix")
    check ("OPENSSL_NO_VENDOR", "1") in env
    check ("OPENSSL_STATIC", "1") in env
    check ("OPENSSL_DIR", "/prefix") in env

  test "stamps no enclosing repository's commit into the version":
    check ("GIT_DIR", AtuinNoGitDir) in atuinEnv("/prefix")
    check not dirExists(AtuinNoGitDir)

suite "atuin vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # Every crates.io package of the `Cargo.lock` inside the `.crate`.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 873

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "atuin"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the daemon's protobuf build is the pure-Rust one":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "protox" in names
    check "protoc-bin-vendored" notin names
    check "openssl-sys" in names

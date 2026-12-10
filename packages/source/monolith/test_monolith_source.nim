## The `monolith` from-source recipe: the `cli` feature alone, TLS through
## rustls on the AWS-LC the crate ships.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import repro_dsl_stdlib/nixpkgs_pin
import ./repro
import ../../interfaces/monolith/repro as monolithInterface

suite "monolith interface":
  test "the release executable is the version the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "monolith")
    check hits.len == 1
    let slices = hits[0].tarballProvisioning
    check slices.len == 1
    for slice in slices:
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.url ==
        "https://github.com/Y2Z/monolith/releases/download/v" &
        MonolithVersion & "/monolith-cli-linux-x86_64"
      # A bare executable, saved under the command's name.
      check slice.archiveType == "raw"
      check slice.executablePath == "monolith"
      check slice.packageId == "monolith@" & MonolithVersion
      check slice.detail.version == MonolithVersion
      check slice.sha256.len == 64
      check slice.lockIdentity == "tarball:monolith@" & MonolithVersion &
        ":linux-x86_64:sha256:" & slice.sha256

  test "the Nix route follows the catalog's nixpkgs pin":
    let hits = registeredPackages().filterIt(it.packageName == "monolith")
    check hits.len == 1
    check hits[0].nixProvisioning.len == 1
    check hits[0].nixProvisioning[0].selector == "nixpkgs#monolith"
    check hits[0].nixProvisioning[0].executablePath == "bin/monolith"
    check hits[0].nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

suite "monolith source recipe":
  test "fetches the monolith crate and publishes the monolith command":
    let spec = registeredFetchSpec("monolithSource")
    check spec.url ==
      "https://static.crates.io/crates/monolith/monolith-2.12.0.crate"
    check spec.hashHex == MonolithCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

    # `monolith-gui` needs the `gui` feature, which stays off.
    let artifacts = registeredArtifacts("monolithSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "monolith"
    check artifacts[0].kind == dakExecutable

  test "pins upstream's latest release":
    check MonolithVersion == "2.12.0"

  test "upstream's default features: no gui, no feature list at all":
    var code = ""
    for line in readFile(currentSourcePath.parentDir / "repro.nim").splitLines:
      if not line.strip().startsWith("#"): code.add(line & "\n")
    check "features =" notin code
    check "noDefaultFeatures" notin code

  test "AWS-LC is the crate's own, built with cc rather than cmake":
    var env: seq[(string, string)]
    for (k, v) in monolithBuildEnv():
      env.add((k, v))
    check ("AWS_LC_SYS_USE_SYSTEM", "0") in env
    check ("AWS_LC_SYS_CMAKE_BUILDER", "0") in env
    let deps = registeredNativeBuildDeps("monolithSource")
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["cmake", "nasm", "perl", "clang", "pkg-config"]:
      check not deps.anyIt(it.startsWith(absent))

  test "links no system library":
    check registeredBuildDeps("monolithSource").len == 0
    check registeredRuntimeDeps("monolithSource").len == 0

suite "monolith vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock file's":
    # 463 crates.io packages in the Cargo.lock monolith 2.12.0 ships; the
    # lock's 464th entry is the crate itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 463

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "monolith"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "TLS is rustls on aws-lc-rs; no OpenSSL":
    let plan = parseVendorManifest(readFile(manifestPath))
    let names = plan.mapIt(it.name)
    for present in ["rustls", "aws-lc-rs", "aws-lc-sys"]:
      check present in names
    for absent in ["openssl-sys", "openssl-src", "native-tls"]:
      check absent notin names

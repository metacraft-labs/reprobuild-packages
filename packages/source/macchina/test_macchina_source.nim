## The `macchina` from-source recipe, and its agreement with the interface.
##
## The recipe builds the crates.io crate; `packages/interfaces/macchina`
## realizes the same package from upstream's release archive. These cases
## pin the crate, the command both realizations publish, the toolchain, the
## bundled-SQLite switch and the vendored closure, so that a bump on one
## side alone, a closure that gains a git library, or a build that starts
## linking the build host's SQLite cannot pass silently.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/macchina/repro as macchinaInterface

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "macchina source recipe":
  test "fetches the macchina crate by the digest crates.io publishes":
    let spec = registeredFetchSpec("macchinaSource")
    check spec.url ==
      "https://static.crates.io/crates/macchina/macchina-6.4.0.crate"
    check spec.hashHex == MacchinaCrateSha256
    check spec.extractStrip == 1

  test "publishes the macchina command and nothing else":
    let artifacts = registeredArtifacts("macchinaSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "macchina"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the C compiler, nothing else":
    # What the recipe declares; the complete set adds the commands of the
    # generated fetch script.
    let deps = registeredAuthoredNativeBuildDeps("macchinaSource")
    let all = registeredNativeBuildDeps("macchinaSource")
    check deps.len == 3
    check deps.anyIt(it.startsWith("cargo "))
    check deps.anyIt(it.startsWith("rustc "))
    check deps.anyIt(it.startsWith("gcc "))
    # The bundled SQLite is built instead of probed for, so neither a
    # pkg-config nor a SQLite package is a build input.
    for absent in ["pkg-config", "sqlite", "cmake", "clang", "git"]:
      check not all.anyIt(it.startsWith(absent))

  test "the bundled SQLite is always the one compiled":
    check MacchinaCargoEnv == @[("SQLITE3_NO_PKG_CONFIG", "1")]

suite "macchina interface":
  test "the release archive is the same version and the same command":
    let slices = interfaceNamed("macchina").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/Macchina-CLI/macchina/releases/download/v" &
      MacchinaVersion & "/macchina-v" & MacchinaVersion &
      "-linux-musl-x86_64.tar.gz"
    check slice.packageId == "macchina@" & MacchinaVersion
    # A slice without a version is offered only to a `uses` that names no
    # version range.
    check slice.detail.version == MacchinaVersion
    check slice.sha256.len == 64
    check slice.lockIdentity == "tarball:macchina@" & MacchinaVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    # The archive holds the executable alone at its root.
    check slice.archiveType == "tar.gz"
    check slice.stripComponents == 0
    check slice.executablePath == "macchina"

suite "macchina vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 236 crates.io packages in the crate's Cargo.lock, besides macchina.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 236

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate is not in its own closure, and none appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name != "macchina"
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "no git library, and SQLite is the one C build":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    for absent in ["git2", "libgit2-sys", "libz-sys", "openssl-sys"]:
      check absent notin names
    check "sqlite3-src" in names
    check "cc" in names

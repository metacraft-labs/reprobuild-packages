## The `serie` from-source recipe: the `serie` commit-graph viewer, a pure
## Rust closure that needs `git` at run time.

import std/[os, sequtils, sets, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

proc crateName(url: string): string =
  ## The crate's name, from its download URL
  ## (`.../crates/<name>/<name>-<version>.crate`). The directory name cannot
  ## give it back when the version itself contains a dash, as
  ## `curl-sys-0.4.91+curl-8.22.0` does.
  url.split('/')[^2]

suite "serie source recipe":
  test "fetches the 0.11.1 crate from crates.io":
    let spec = registeredFetchSpec("serieSource")
    check spec.url == "https://static.crates.io/crates/serie/serie-0.11.1.crate"
    check spec.hashHex == SerieCrateSha256
    check spec.extractStrip == 1
    let versions = registeredVersions("serieSource")
    check versions.len == 1
    check versions[0].version == SerieVersion
    check versions[0].sourceRevision == "v" & SerieVersion

  test "realizes the version the release-archive arm fetches":
    # Two realizations of one package: the interface's Linux archive and
    # this build must not drift apart.
    let iface = readFile(currentSourcePath.parentDir.parentDir.parentDir /
      "interfaces" / "serie" / "repro.nim")
    check ("SerieVersion = \"" & SerieVersion & "\"") in iface

  test "publishes the serie command":
    let artifacts = registeredArtifacts("serieSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "serie"
    check artifacts[0].kind == dakExecutable

  test "needs no C library":
    let deps = registeredNativeBuildDeps("serieSource") &
      registeredBuildDeps("serieSource")
    for absent in ["openssl", "zlib", "libgit2", "libxcb", "wayland",
                   "pkg-config", "perl", "cmake"]:
      check not deps.anyIt(it.startsWith(absent))

  test "declares the Rust toolchain and, off Windows, the linker driver":
    let deps = registeredNativeBuildDeps("serieSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "runs git at run time":
    check "git >=2.22" in registeredRuntimeDeps("serieSource")

suite "serie vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lock's":
    # The crate's Cargo.lock has 294 crates.io entries besides serie itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 294

  test "every entry is a full crates.io pin":
    for entry in parseVendorManifest(readFile(manifestPath)):
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.url.endsWith("/" & entry.directoryName & ".crate")
      check entry.directoryName.startsWith(crateName(entry.url) & "-")
      check crateName(entry.url) != "serie"

  test "no crate appears twice":
    var seen = initHashSet[string]()
    for entry in parseVendorManifest(readFile(manifestPath)):
      check entry.directoryName notin seen
      seen.incl(entry.directoryName)

  test "the terminal and clipboard crates are vendored":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(crateName(it.url))
    for name in ["ratatui", "crossterm", "arboard", "x11rb",
                 "wayland-client"]:
      check name in names

## The `biome` from-source recipe.
##
## biome is one member of a large Cargo workspace whose closure mixes
## crates.io crates with a git source. The cases below read back what a bump
## has to keep in step: the tag archive and its digest, the workspace member
## and the version stamped into it, the C toolchain the closure uses, and the
## vendored closure with the de-inherited manifests its git crates need.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

const ReactCompilerCommit = "78c2d377d79a7284339fc24b560dd503daf314cc"

suite "biome source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("biomeSource")
    check spec.url == "https://github.com/biomejs/biome/archive/refs/tags/" &
      "@biomejs/biome@2.6.10.tar.gz"
    check spec.hashHex == BiomeSourceSha256
    # The archive wraps its tree in `biome--biomejs-biome-2.6.10/`.
    check spec.extractStrip == 1

  test "publishes the biome command":
    let artifacts = registeredArtifacts("biomeSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "biomeSource"
    check artifacts[0].artifactName == "biome"
    check artifacts[0].kind == dakExecutable

  test "stamps the release version":
    # Read with `option_env!`; unset, the command reports `0.0.0`.
    check ("BIOME_VERSION", "2.6.10") in BiomeBuildEnv
    check BiomeVersion == "2.6.10"

  test "declares the C toolchain only where the closure uses it":
    let deps = registeredNativeBuildDeps("biomeSource")
    check "cargo >=1.97" in deps
    check "rustc >=1.97" in deps
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))
      check "make" in deps
    for absent in ["nasm", "perl", "cmake", "clang", "pkg-config", "pkgconf"]:
      check not deps.anyIt(it.startsWith(absent))

  test "declares git for the crates the closure takes from a git source":
    # The vendor step clones the React compiler's repository for them; a
    # build without `git` fails there with `git: command not found`.
    let manifest = currentSourcePath.parentDir / "cargo-vendor.manifest"
    check parseVendorManifest(readFile(manifest)).anyIt(it.gitSource.len > 0)
    check "git" in registeredAuthoredNativeBuildDeps("biomeSource")

suite "biome vendored closure":
  let recipeDir = currentSourcePath.parentDir
  let manifestPath = recipeDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # Cargo.lock lists 688 packages: 112 workspace members and 576 crates.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 576
    check plan.countIt(it.gitSource.len == 0) == 564

  test "every crates.io entry is a full pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      if entry.gitSource.len > 0:
        continue
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the git crates come from one pinned commit":
    let plan = parseVendorManifest(readFile(manifestPath))
    let git = plan.filterIt(it.gitSource.len > 0)
    check git.len == 12
    for entry in git:
      check entry.name.startsWith("react_compiler")
      check entry.gitUrl == "https://github.com/react/react"
      check entry.gitCommit == ReactCompilerCommit

  test "every git crate has its de-inherited manifest":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      if entry.gitSource.len == 0:
        continue
      let overrideManifest =
        recipeDir / "cargo-vendor-overrides" / entry.directoryName /
        "Cargo.toml"
      check fileExists(overrideManifest)
      check not readFile(overrideManifest).contains(".workspace = true")

  test "no workspace member and no duplicate is in the closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check not entry.name.startsWith("biome_")
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that compile C on Linux are present":
    # Matched on the directory name: `tikv-jemalloc-sys`'s version
    # (`0.7.1+5.3.1-0-g81034ce…`) carries hyphens, so the name the manifest
    # reader recovers by splitting at the last one is not the crate's name.
    let dirs = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.directoryName)
    check "ring-0.17.13" in dirs
    check dirs.anyIt(it.startsWith("tikv-jemalloc-sys-0.7.1+"))

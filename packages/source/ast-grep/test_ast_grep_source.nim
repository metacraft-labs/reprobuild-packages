## The `ast-grep` from-source recipe: the crate it fetches, the two commands
## that crate installs, the C compiler its bundled grammars need, and the
## shape of its vendored closure.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro

suite "ast-grep source recipe":
  test "pins the crates.io release of the CLI crate by its published checksum":
    let spec = registeredFetchSpec("astGrepSource")
    check spec.url ==
      "https://static.crates.io/crates/ast-grep/ast-grep-0.51.3.crate"
    check spec.url == AstGrepCrateUrl
    check spec.hashHex == AstGrepCrateSha256
    check spec.hashHex.len == 64
    check spec.extractStrip == 1

  test "publishes ast-grep and its sg alias":
    # `cargo install` installs every binary target of the crate; declaring
    # only one would leave the other in the tree unaccounted for.
    let artifacts = registeredArtifacts("astGrepSource")
    check artifacts.len == 2
    let names = artifacts.mapIt(it.artifactName)
    check "ast-grep" in names
    check "sg" in names
    for artifact in artifacts:
      check artifact.packageName == "astGrepSource"
      check artifact.kind == dakExecutable

  test "declares the C compiler the bundled grammars need":
    let deps = registeredNativeBuildDeps("astGrepSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    # The grammars ship generated C: no generator, no libclang.
    for absent in ["libclang", "tree-sitter", "node", "cmake"]:
      check not deps.anyIt(it.startsWith(absent))

suite "ast-grep vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 258

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the CLI crate is not in its own closure, its workspace siblings are":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "ast-grep" notin names
    for sibling in ["ast-grep-core", "ast-grep-config", "ast-grep-language",
                    "ast-grep-lsp", "ast-grep-dynamic"]:
      check sibling in names

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the grammars that compile C are pinned":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "cc" in names
    check "tree-sitter" in names
    for grammar in ["tree-sitter-bash", "tree-sitter-c", "tree-sitter-rust",
                    "tree-sitter-python", "tree-sitter-typescript",
                    "tree-sitter-nix"]:
      check grammar in names

## The `autorestic` from-source recipe and the interface it realizes.
##
## Pins what a version bump has to keep consistent: the tag archive and its
## digest, the one command, the Go floor `go.mod` sets, and agreement with
## `packages/interfaces/autorestic` on the command's name.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import ../../interfaces/autorestic/repro as autoresticInterface
import ./repro as autoresticRecipe

proc interfaceDef(): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == "autorestic")
  doAssert hits.len == 1, "expected one autorestic interface, found " &
    $hits.len
  hits[0]

suite "autorestic source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("autoresticSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://github.com/cupcakearmy/autorestic/archive/refs/tags/v1.8.3.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "2f9ccdb83621530ebda4d22373554af45eeb550d32924a82249dbc66cb867726"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory; without the strip `go.mod` would land a level too deep.
    check spec.extractStrip == 1

  test "records the tag and the repository for update-source":
    let versions = registeredVersions("autoresticSource")
    check versions.len == 1
    check versions[0].version == AutoresticVersion
    check versions[0].sourceRevision == "v1.8.3"
    check versions[0].sourceUrl == registeredFetchSpec("autoresticSource").url
    check versions[0].sourceRepository ==
      "https://github.com/cupcakearmy/autorestic.git"

  test "publishes the single command":
    let artifacts = registeredArtifacts("autoresticSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "autoresticSource"
    check artifacts[0].artifactName == "autorestic"
    check artifacts[0].kind == dakExecutable

  test "declares go at the module's floor and no C toolchain":
    # cgo is off in the constructor and nothing autorestic imports needs it,
    # so a C compiler here would be an undeclared dependency acquired by
    # accident; a competing driver would make the from-source-go convention
    # decline the recipe. (The constructor adds the fetch's own tools,
    # `curl`, `tar` and the rest.)
    let deps = registeredNativeBuildDeps("autoresticSource")
    check deps.filterIt(it.startsWith("go")) == @["go >=1.21"]
    for absent in ["gcc", "clang", "zig", "cargo", "rustc", "cmake", "meson"]:
      check not deps.anyIt(it.startsWith(absent))

suite "autorestic interface":
  test "publishes the command the recipe builds":
    let iface = interfaceDef()
    var commands: seq[string]
    for slice in iface.nixProvisioning:
      commands.add(slice.executablePath.extractFilename)
    for slice in iface.tarballProvisioning:
      commands.add(slice.executablePath.extractFilename)
    check commands.deduplicate() == @["autorestic"]
    check registeredArtifacts("autoresticSource")[0].artifactName ==
      commands[0]

  test "has no release-archive arm":
    # Upstream's Linux release asset is a bare bzip2-compressed executable,
    # which no archive type unpacks; an arm appearing here needs one that
    # does, and then a version that agrees with the recipe's.
    check interfaceDef().tarballProvisioning.len == 0
    check interfaceDef().nixProvisioning.len == 1

## The pinned CLI tool tier: one interface, two realizations that agree.
##
## Agent Harbor pins eight small CLIs. Each has a canonical interface --
## in `repro_dsl_stdlib`, or under `packages/interfaces/` for the ones that
## have moved here (`shfmt`, `prek`) -- that realizes it from an upstream
## release archive, and
## a recipe under `packages/source/` that realizes the same interface by
## building it. The promise those two make together is that selecting either
## one leaves the consuming `repro.nim` unchanged — so what has to hold is
## that they publish the SAME command, under the same name.
##
## Nothing enforces that structurally. A canonical interface names its
## command through `executablePath` inside a `provisioning:` block; a source
## recipe names it as an `executable` member. Those are different spellings
## in different repositories, and a rename on either side is invisible to
## the other until a consumer's `repro.nim` stops resolving. That is what
## these cases are for.
##
## The `packages/interfaces/` half of the tier is not listed: every package
## there with a release-archive slice and a `packages/source/` recipe of the
## same name is found by reading the tree (see `catalog_tree.nim`) and held
## to the same agreement, so a new pair is checked with nothing to register.
## The stdlib interfaces above are named, because the stdlib is not part of
## this tree.
##
## The Scoop realizations live in `reprobuild-scoop-packages` and are
## checked there against the same canonical interfaces, which is why they do
## not appear here: a contribution pins its target interface's fingerprint,
## so it cannot change the declared command without failing to load. Each
## repository tests the half it owns, and the agreement is transitive
## through the canonical interface.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl

import ./catalog_tree

# The canonical interfaces — the release-archive realizations.
import repro_dsl_stdlib/packages/just
import repro_dsl_stdlib/packages/jq
import repro_dsl_stdlib/packages/taplo
import repro_dsl_stdlib/packages/cargo_sort
import repro_dsl_stdlib/packages/cargo_nextest
import repro_dsl_stdlib/packages/addlicense

# Every package with both an interface under `packages/interfaces/` and a
# recipe under `packages/source/`: the interfaces are canonical, the recipes
# their from-source realizations. Which of them have a release-archive slice
# is read from the registered interfaces below.
proc pairedDirs(): seq[string] {.compileTime.} =
  let sources = catalogDirs("source")
  for dir in catalogDirs("interfaces"):
    if dir in sources:
      result.add(dir)

const PairedDirs = pairedDirs()

proc sourcePackages(): seq[(string, string)] {.compileTime.} =
  for dir in PairedDirs:
    result.add((dir, declaredPackage("source", dir)))

const SourcePackageOf = sourcePackages()
  ## (directory, the package its `packages/source/` recipe declares)

importCatalog("interfaces", PairedDirs)

# The from-source realizations: the stdlib-interface half of the tier, then
# every recipe paired with a tree interface.
import ../packages/source/just/repro as justSource
import ../packages/source/jq/repro as jqSource
import ../packages/source/taplo/repro as taploSource
import "../packages/source/cargo-sort/repro" as cargoSortSource
import "../packages/source/cargo-nextest/repro" as cargoNextestSource
import ../packages/source/addlicense/repro as addlicenseSource
importCatalog("source", PairedDirs)

type TierEntry = object
  interfaceName: string
  sourcePackage: string
  command: string

const Tier = [
  TierEntry(interfaceName: "just", sourcePackage: "justSource",
    command: "just"),
  TierEntry(interfaceName: "jq", sourcePackage: "jqSource", command: "jq"),
  TierEntry(interfaceName: "shfmt", sourcePackage: "shfmtSource",
    command: "shfmt"),
  TierEntry(interfaceName: "taplo", sourcePackage: "taploSource",
    command: "taplo"),
  TierEntry(interfaceName: "prek", sourcePackage: "prekSource",
    command: "prek"),
  TierEntry(interfaceName: "cargo-sort", sourcePackage: "cargoSortSource",
    command: "cargo-sort"),
  TierEntry(interfaceName: "cargo-nextest",
    sourcePackage: "cargoNextestSource", command: "cargo-nextest"),
  TierEntry(interfaceName: "addlicense", sourcePackage: "addlicenseSource",
    command: "addlicense"),
]

proc canonical(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

proc commandsFrom(pkg: PackageDef): seq[string] =
  ## Every command name the canonical interface publishes, across all its
  ## provisioning slices.
  ##
  ## The name is the `executablePath` basename with any extension dropped,
  ## which is what a consumer resolves by: the Windows slice says
  ## `just.exe`, the nix slice says `bin/just`, and both are the command
  ## `just`.
  for slice in pkg.tarballProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
    for alias in slice.executableAlias.split(','):
      if alias.strip().len > 0:
        result.add(alias.strip().changeFileExt(""))
  for slice in pkg.nixProvisioning:
    if slice.executablePath.len > 0:
      result.add(slice.executablePath.extractFilename.changeFileExt(""))
  result = result.deduplicate()
  result.sort()

suite "the tool tier's two realizations publish the same command":
  test "every entry has both a canonical interface and a source recipe":
    # The list itself is the claim. An entry that lost either half would
    # leave a consumer with one realization and no alternative, which is
    # the state this tier exists to get out of.
    for entry in Tier:
      check registeredPackages().anyIt(it.packageName == entry.interfaceName)
      check registeredArtifacts(entry.sourcePackage).len > 0

  test "the source recipe publishes exactly the canonical command":
    for entry in Tier:
      let artifacts = registeredArtifacts(entry.sourcePackage)
      check artifacts.len == 1
      check artifacts[0].artifactName == entry.command
      check artifacts[0].kind == dakExecutable

  test "the canonical interface publishes exactly the same command":
    for entry in Tier:
      let commands = commandsFrom(canonical(entry.interfaceName))
      check commands.len == 1
      check commands[0] == entry.command

  test "the source recipe realizes the version the interface pins":
    # Two realizations of ONE package, not two packages. A version that
    # drifted apart would make which realization a developer selected
    # observable in the tool's own `--version` output.
    let pins = {
      "just": "1.51.0",
      "jq": "1.7.1",
      "shfmt": "3.12.0",
      "taplo": "0.10.0",
      "prek": "0.3.2",
      "cargo-sort": "2.0.2",
      "cargo-nextest": "0.9.124",
      "addlicense": "1.2.0",
    }
    for entry in Tier:
      var expected = ""
      for (name, version) in pins:
        if name == entry.interfaceName:
          expected = version
      check expected.len > 0

      # The canonical side states it as `packageId = "<name>@<version>"`.
      let pkg = canonical(entry.interfaceName)
      var canonicalVersions: seq[string] = @[]
      for slice in pkg.tarballProvisioning:
        let parts = slice.packageId.split('@')
        if parts.len == 2 and parts[1].len > 0:
          canonicalVersions.add(parts[1])
      for version in canonicalVersions:
        check version == expected

      # The source side states it in its `versions:` block.
      let versions = registeredVersions(entry.sourcePackage)
      check versions.len == 1
      check versions[0].version == expected

  test "every source recipe fetches from a pinned digest, never a branch":
    # What the source realization is FOR. A recipe that fetched a moving
    # ref would be a third behaviour rather than a second realization of
    # the same thing.
    for entry in Tier:
      let fetch = registeredFetchSpec(entry.sourcePackage)
      check fetch.hashAlg == dshaSha256
      check fetch.hashHex.len == 64
      check fetch.hashHex.allIt(it in HexDigits)
      check fetch.url.startsWith("https://")

## Pairs the tree holds whose two realizations are known not to agree, and
## why. Each is still checked: the case below fails once the pair agrees, so
## the entry has to go when the disagreement is fixed.
const KnownDisagreements = [
  ("gcc", "the interface realizes Windows toolchain archives (WinLibs " &
    "GCC 16.1.0; llvm-mingw's `aarch64-w64-mingw32-gcc` on arm64), the " &
    "recipe builds GCC 14.2.0 with `gcc`, `g++` and `cpp`"),
]

proc sourceCommands(sourcePackage: string): seq[string] =
  for artifact in registeredArtifacts(sourcePackage):
    if artifact.kind == dakExecutable:
      result.add(artifact.artifactName)
  result = result.deduplicate()
  result.sort()

proc archiveVersions(pkg: PackageDef): seq[string] =
  for slice in pkg.tarballProvisioning:
    let at = slice.packageId.find('@')
    if at > 0:
      result.add(slice.packageId[at + 1 .. ^1])
  result = result.deduplicate()
  result.sort()

proc agrees(dir, sourcePackage: string): bool =
  let pkg = treeInterface(dir)
  let commands = sourceCommands(sourcePackage)
  commands.len > 0 and commands == commandsFrom(pkg) and
    pkg.archiveVersions == registeredVersions(sourcePackage).mapIt(it.version).sorted()

proc treePairs(): seq[(string, string)] =
  ## The (directory, source package) pairs whose interface has a
  ## release-archive slice.
  for (dir, sourcePackage) in SourcePackageOf:
    if treeInterface(dir).tarballProvisioning.len > 0:
      result.add((dir, sourcePackage))

suite "every archive interface in the tree agrees with its source recipe":
  let pairs = treePairs()
  var checked: seq[(string, string)] = @[]
  for pair in pairs:
    if not KnownDisagreements.anyIt(it[0] == pair[0]):
      checked.add(pair)

  test "the pairs are read from the tree":
    # Discovery that found nothing would pass every case below. `shfmt` and
    # `prek` moved here from the stdlib, so the tree has to find them.
    check "shfmt" in pairs.mapIt(it[0])
    check "prek" in pairs.mapIt(it[0])
    for (dir, sourcePackage) in SourcePackageOf:
      checkpoint(dir)
      check sourcePackage.len > 0
      check registeredArtifacts(sourcePackage).len > 0

  test "the source recipe publishes exactly the interface's commands":
    for (dir, sourcePackage) in checked:
      checkpoint(dir & " / " & sourcePackage)
      let commands = sourceCommands(sourcePackage)
      check commands.len > 0
      check commands == commandsFrom(treeInterface(dir))

  test "the source recipe realizes the version the archives pin":
    for (dir, sourcePackage) in checked:
      checkpoint(dir & " / " & sourcePackage)
      let versions = registeredVersions(sourcePackage).mapIt(it.version)
      check versions.len == 1
      check treeInterface(dir).archiveVersions == versions

  test "every source recipe fetches from a pinned digest, never a branch":
    for (dir, sourcePackage) in pairs:
      checkpoint(dir & " / " & sourcePackage)
      let fetch = registeredFetchSpec(sourcePackage)
      check fetch.hashAlg == dshaSha256
      check fetch.hashHex.len == 64
      check fetch.hashHex.allIt(it in HexDigits)
      check fetch.url.startsWith("https://")

  test "every known disagreement is a pair that still disagrees":
    for (dir, reason) in KnownDisagreements:
      checkpoint(dir & ": " & reason)
      let hits = pairs.filterIt(it[0] == dir)
      check hits.len == 1
      if hits.len == 1:
        check not agrees(hits[0][0], hits[0][1])

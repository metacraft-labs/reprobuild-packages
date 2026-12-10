## Every release-archive slice in the catalog has to agree with itself, and
## the lint and formatting tools' interfaces (RunQuota's, reprobuild's
## `actionlint`, and Agent Harbor's `oq`) are held to their exact releases.
##
## A slice spells its version, platform and digest several times over -- in
## the URL, the `packageId`, the `cpu`/`os` pair and the `lockIdentity` -- and
## each is typed by hand. A bump or a copied slice that updated one and not
## the others still compiles and still realizes, but locks one thing and
## fetches another: the lock would name the Windows digest for a Linux slice,
## or two slices would claim the same platform and the first would silently
## win. These cases read the registered slices back and hold them to one
## shape. They say nothing about whether a digest is RIGHT -- each module's
## header records how its digests were checked against the downloaded bytes.
##
## The first suite covers every interface under `packages/interfaces/` that
## has a `tarball` arm, found by importing the whole directory (see
## `catalog_tree.nim`), so a new package is checked with nothing to
## register. The suites after it pin what only a named package can say: its
## release URL, its command, how its archives are laid out.

import std/[json, os, sequtils, sets, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

import ./catalog_tree

importCatalog("interfaces")

const InterfaceDirs = catalogDirs("interfaces")

const Interfaces = [
  ("shellcheck", "0.11.0", "https://github.com/koalaman/shellcheck/releases/download/v0.11.0/"),
  ("shfmt", "3.12.0", "https://github.com/mvdan/sh/releases/download/v3.12.0/"),
  ("typos", "1.45.0", "https://github.com/crate-ci/typos/releases/download/v1.45.0/"),
  ("prek", "0.3.2", "https://github.com/j178/prek/releases/download/v0.3.2/"),
  ("nixfmt", "1.2.0", "https://github.com/NixOS/nixfmt/releases/download/v1.2.0/"),
  ("actionlint", "1.7.9", "https://github.com/rhysd/actionlint/releases/download/v1.7.9/"),
  ("lychee", "0.23.0", "https://github.com/lycheeverse/lychee/releases/download/lychee-v0.23.0/"),
  ("oq", "0.1.0", "https://github.com/agent-harbor/oq/releases/download/v0.1.0/"),
]

## Interfaces with no Nix realization. nixpkgs's `oq` attribute is a
## different program that happens to share the name (Blacksmoke16's jq
## wrapper for YAML and XML), so `nixpkgs#oq` would realize the wrong tool.
const TarballOnly = ["oq"]

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

proc archiveInterfaces(): seq[PackageDef] =
  ## Every interface under `packages/interfaces/` with at least one
  ## release-archive slice. An interface module registers the package its
  ## directory is named after; one that registers it under another name is
  ## reported here rather than skipped.
  for dir in InterfaceDirs:
    let pkg = treeInterface(dir)
    if pkg.tarballProvisioning.len > 0:
      result.add(pkg)

proc versionOf(slice: TarballProvisioningDef): string =
  let at = slice.packageId.find('@')
  if at > 0: slice.packageId[at + 1 .. ^1] else: ""

proc platformKey(slice: TarballProvisioningDef): string =
  if slice.os.len == 0 and slice.cpu.len == 0: ""
  else: slice.os & "-" & slice.cpu

proc covered(slice: TarballProvisioningDef): seq[string] =
  ## The concrete platforms a slice matches: an empty or `any` axis matches
  ## every value of it, and `darwin` is the engine's other spelling of
  ## `macos`.
  let oses =
    case slice.os
    of "", "any": @["windows", "linux", "macos"]
    of "darwin": @["macos"]
    else: @[slice.os]
  let cpus =
    if slice.cpu in ["", "any"]: @["x86_64", "aarch64"] else: @[slice.cpu]
  for os in oses:
    for cpu in cpus:
      result.add(os & "-" & cpu)

## Interfaces whose download URL does not spell the version the slice
## locks, and why. Every other slice's URL names its version, as written or
## with `_` for `.` (`iTerm2-3_7_6.zip`).
const UnversionedUrls = [
  ("cursor", "a build path keyed by the release's commit"),
  ("sqlite3", "sqlite.org's seven-digit encoding (3.53.4 is 3530400)"),
]

suite "every release-archive slice in the catalog":
  let interfaces = archiveInterfaces()

  test "the catalog is read from the tree":
    # Discovery that found nothing would pass every case below.
    check interfaces.len > 0
    for (name, _, _) in Interfaces:
      checkpoint(name)
      check interfaces.anyIt(it.packageName == name)
    for (name, _) in UnversionedUrls:
      checkpoint(name)
      check interfaces.anyIt(it.packageName == name)

  test "packageId, lockIdentity and URL name one version and one digest":
    for pkg in interfaces:
      let unversioned = UnversionedUrls.anyIt(it[0] == pkg.packageName)
      for slice in pkg.tarballProvisioning:
        checkpoint(pkg.packageName & " " & slice.platformKey & ": " & slice.url)
        let version = slice.versionOf
        check version.len > 0
        check slice.packageId == pkg.packageName & "@" & version
        let platform =
          if slice.platformKey.len > 0: ":" & slice.platformKey else: ""
        check slice.lockIdentity == "tarball:" & slice.packageId & platform &
          ":sha256:" & slice.sha256
        check slice.url.startsWith("https://")
        if not unversioned:
          check version in slice.url or version.replace('.', '_') in slice.url
        # An arm ranked by version states the release it locks; an MSYS2
        # package adds its `-<pkgrel>` build number to that.
        if slice.detail.version.len > 0:
          check version == slice.detail.version or
            version.startsWith(slice.detail.version & "-")

  test "every digest is a lowercase SHA-256, and no two slices share one":
    for pkg in interfaces:
      var digests = initHashSet[string]()
      var urls = initHashSet[string]()
      for slice in pkg.tarballProvisioning:
        checkpoint(pkg.packageName & " " & slice.platformKey & ": " & slice.url)
        check slice.sha256.len == 64
        check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
        # A slice copied to a new platform that kept the old URL or digest
        # fetches, or verifies, the other platform's bytes.
        check slice.sha256 notin digests
        check slice.url notin urls
        digests.incl(slice.sha256)
        urls.incl(slice.url)

  test "no platform is claimed twice, and every slice names a known one":
    for pkg in interfaces:
      var seen = initHashSet[string]()
      for slice in pkg.tarballProvisioning:
        checkpoint(pkg.packageName & " " & slice.platformKey & ": " & slice.url)
        check slice.cpu in ["", "any", "x86_64", "aarch64"]
        check slice.os in ["", "any", "windows", "linux", "macos", "darwin"]
        for platform in slice.covered:
          check platform notin seen
          seen.incl(platform)

  test "the strip leaves a relative executable path":
    for pkg in interfaces:
      for slice in pkg.tarballProvisioning:
        checkpoint(pkg.packageName & " " & slice.platformKey & ": " &
          slice.archiveType & " strip " & $slice.stripComponents)
        check slice.stripComponents >= 0
        # A bare download, a disk image and an installer package have no
        # wrapping directory for a strip to remove.
        if slice.archiveType in ["raw", "dmg", "pkg", "msi"]:
          check slice.stripComponents == 0
        if slice.archiveType == "raw":
          check '/' notin slice.executablePath
        check slice.executablePath.len > 0
        check not slice.executablePath.isAbsolute
        check '\\' notin slice.executablePath
        check ".." notin slice.executablePath.split('/')

suite "lint tool interfaces":
  test "every slice's identity agrees with its URL, platform and digest":
    for (name, version, releaseBase) in Interfaces:
      let pkg = interfaceNamed(name)
      for slice in pkg.tarballProvisioning:
        checkpoint(name & " " & slice.os & "-" & slice.cpu & ": " & slice.url)
        check slice.url.startsWith(releaseBase)
        check slice.packageId == name & "@" & version
        check slice.sha256.len == 64
        check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
        check slice.lockIdentity == "tarball:" & name & "@" & version & ":" &
          slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256

  test "no platform is claimed twice, and every slice names one":
    for (name, _, _) in Interfaces:
      var seen = initHashSet[string]()
      for slice in interfaceNamed(name).tarballProvisioning:
        checkpoint(name & " " & slice.url)
        check slice.cpu in ["x86_64", "aarch64"]
        check slice.os in ["windows", "linux", "macos"]
        let key = slice.os & "-" & slice.cpu
        check key notin seen
        seen.incl(key)

  test "the command is the package's own name on every platform":
    for (name, _, _) in Interfaces:
      let pkg = interfaceNamed(name)
      for slice in pkg.tarballProvisioning:
        checkpoint(name & " " & slice.os & "-" & slice.cpu)
        let expected = (if slice.os == "windows": name & ".exe" else: name)
        check slice.executablePath == expected
      if name in TarballOnly:
        check pkg.nixProvisioning.len == 0
        continue
      check pkg.nixProvisioning.len == 1
      check pkg.nixProvisioning[0].selector == "nixpkgs#" & name
      check pkg.nixProvisioning[0].executablePath == "bin/" & name
      check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "archives that wrap their payload in a directory strip it":
    # shellcheck's and prek's tarballs put the binary under a
    # `<name>-<version-or-target>/` directory; typos's tarballs and every zip
    # here hold it at the root. A wrong strip realizes a prefix whose
    # declared command does not exist.
    for (name, _, _) in Interfaces:
      for slice in interfaceNamed(name).tarballProvisioning:
        checkpoint(name & " " & slice.url)
        let wrapped =
          (name == "shellcheck" and slice.archiveType == "tar.xz") or
          (name == "prek" and slice.archiveType == "tar.gz") or
          name == "oq"
        check slice.stripComponents == (if wrapped: 1 else: 0)

suite "oq's release archives":
  # Upstream names its archives with Node's platform spellings
  # (`win32-x64`, `darwin-arm64`), not the DSL's `os`/`cpu`, so the mapping
  # between the two is typed by hand in every slice. A slice whose URL names
  # one platform and whose `cpu`/`os` claim another still passes the shape
  # checks above.
  const Base = "https://github.com/agent-harbor/oq/releases/download/v0.1.0/"
  const Published = [
    ("windows", "x86_64", "win32-x64"),
    ("windows", "aarch64", "win32-arm64"),
    ("linux", "x86_64", "linux-x64"),
    ("linux", "aarch64", "linux-arm64"),
    ("macos", "aarch64", "darwin-arm64"),
  ]

  test "one tar.gz slice per published platform, and only those":
    let slices = interfaceNamed("oq").tarballProvisioning
    check slices.len == Published.len
    for (os, cpu, upstream) in Published:
      checkpoint(os & "-" & cpu)
      let hits = slices.filterIt(it.os == os and it.cpu == cpu)
      check hits.len == 1
      if hits.len == 1:
        check hits[0].url == Base & "oq-v0.1.0-" & upstream & ".tar.gz"
        check hits[0].archiveType == "tar.gz"
        # The engine offers an arm with no `version` to unranged uses
        # only, and Agent Harbor names its tools with a range
        # (`"oq >=0.1"`).
        check hits[0].detail.version == "0.1.0"

suite "repomix's npm realization":
  # Not a release archive: the npm registry tarball, run by `node`, with its
  # runtime dependency closure from `closures/repomix.manifest`. So it is
  # held to its own shape rather than the release-archive one above.
  let pkg = interfaceNamed("repomix")
  let manifestPath = currentSourcePath.parentDir.parentDir / "packages" /
    "interfaces" / "repomix" / "closures" / "repomix.manifest"

  test "one platform-neutral slice, launched by node":
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    # JavaScript and WebAssembly: the same bytes on every host.
    check slice.cpu == ""
    check slice.os == ""
    check slice.url == "https://registry.npmjs.org/repomix/-/repomix-1.18.1.tgz"
    check slice.packageId == "repomix@1.18.1"
    check slice.lockIdentity == "tarball:repomix@1.18.1:sha256:" & slice.sha256
    check slice.stripComponents == 1
    check slice.executablePath == "bin/repomix.cjs"
    check slice.executableAlias == "repomix"
    check slice.launcher == "node"
    check slice.closureManifest == "closures/repomix.manifest"
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#repomix"

  test "every closure entry is a pinned registry archive under node_modules":
    var paths = initHashSet[string]()
    var count = 0
    for line in readFile(manifestPath).splitLines():
      if line.len == 0 or line.startsWith("#"):
        continue
      let fields = line.splitWhitespace()
      checkpoint(line)
      check fields.len == 3
      check fields[0].startsWith("node_modules/")
      check ".." notin fields[0]
      check fields[0] notin paths
      paths.incl(fields[0])
      check fields[1].len == 64
      check fields[1].allIt(it in {'0' .. '9', 'a' .. 'f'})
      check fields[2].startsWith("https://registry.npmjs.org/")
      inc count
    # The 170 archives `npm install --omit=dev` installs for 1.18.1 from
    # upstream's lock. A count that moved without the version moving means
    # the pin and its closure have come apart.
    check count == 170
    # Two of them nest a second version under their dependent, where npm
    # puts a version that conflicts with the hoisted one.
    check "node_modules/body-parser/node_modules/content-type" in paths

suite "markdownlint-cli2's npm realization":
  # Like repomix: the npm registry tarball, run by `node`, with its runtime
  # closure from `closures/markdownlint-cli2.manifest`. Upstream commits no
  # lock, so the lock that closure was generated from is committed beside it.
  let pkg = interfaceNamed("markdownlint-cli2")
  let closures = currentSourcePath.parentDir.parentDir / "packages" /
    "interfaces" / "markdownlint-cli2" / "closures"

  test "one platform-neutral slice, launched by node":
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.cpu == ""
    check slice.os == ""
    check slice.url ==
      "https://registry.npmjs.org/markdownlint-cli2/-/markdownlint-cli2-0.21.0.tgz"
    check slice.packageId == "markdownlint-cli2@0.21.0"
    check slice.lockIdentity ==
      "tarball:markdownlint-cli2@0.21.0:sha256:" & slice.sha256
    check slice.stripComponents == 1
    check slice.executablePath == "markdownlint-cli2-bin.mjs"
    check slice.executableAlias == "markdownlint-cli2"
    check slice.launcher == "node"
    check slice.closureManifest == "closures/markdownlint-cli2.manifest"
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].selector == "nixpkgs#markdownlint-cli2"
    check pkg.nixProvisioning[0].executablePath == "bin/markdownlint-cli2"

  test "the closure is the committed lock's runtime tree, pinned":
    var paths = initHashSet[string]()
    for line in readFile(closures / "markdownlint-cli2.manifest").splitLines():
      if line.len == 0 or line.startsWith("#"):
        continue
      let fields = line.splitWhitespace()
      checkpoint(line)
      check fields.len == 3
      check fields[0].startsWith("node_modules/")
      check ".." notin fields[0]
      check fields[0] notin paths
      paths.incl(fields[0])
      check fields[1].len == 64
      check fields[1].allIt(it in {'0' .. '9', 'a' .. 'f'})
      check fields[2].startsWith("https://registry.npmjs.org/")
    # The lock has no dev dependencies (they were removed before locking),
    # so every package it records is in the closure, and nothing else is.
    let lock = parseJson(readFile(closures / "markdownlint-cli2.package-lock.json"))
    check lock["packages"][""]["name"].getStr == "markdownlint-cli2"
    check lock["packages"][""]["version"].getStr == "0.21.0"
    var locked = initHashSet[string]()
    for key, _ in lock["packages"]:
      if key.len > 0:
        locked.incl(key)
    check paths == locked
    check paths.len == 84
    check "node_modules/markdownlint" in paths

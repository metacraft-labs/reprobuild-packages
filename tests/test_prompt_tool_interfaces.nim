## The prompt tools' interfaces (`oh-my-posh`, `powerline-go`): every
## hand-written identity in a release-archive slice has to agree with the
## others, and each platform upstream publishes has exactly one slice.
##
## The same shape `test_lint_tool_interfaces` holds the lint tools to: a
## slice spells its version, platform and digest in the URL, the
## `packageId`, the `cpu`/`os` pair and the `lockIdentity`, and a copied
## slice that updated one and not the others still compiles. These cases say
## nothing about whether a digest is RIGHT -- each module's header records
## how its digests were checked against upstream's checksums file.

import std/[sequtils, sets, strutils, unittest]

import repro_project_dsl

import "../packages/interfaces/oh-my-posh/repro" as ohMyPoshInterface
import "../packages/interfaces/powerline-go/repro" as powerlineGoInterface

const Interfaces = [
  ("oh-my-posh", "33.4.2",
   "https://github.com/JanDeDobbeleer/oh-my-posh/releases/download/v33.4.2/posh-"),
  ("powerline-go", "1.26",
   "https://github.com/justjanne/powerline-go/releases/download/v1.26/powerline-go-"),
]

## Upstream's platform spellings, by the DSL's `os`/`cpu`.
const Published = [
  ("windows", "x86_64", "windows-amd64.exe"),
  ("windows", "aarch64", "windows-arm64.exe"),
  ("linux", "x86_64", "linux-amd64"),
  ("linux", "aarch64", "linux-arm64"),
  ("macos", "x86_64", "darwin-amd64"),
  ("macos", "aarch64", "darwin-arm64"),
]

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "prompt tool interfaces":
  test "every slice's identity agrees with its URL, platform and digest":
    for (name, version, releaseBase) in Interfaces:
      for slice in interfaceNamed(name).tarballProvisioning:
        checkpoint(name & " " & slice.os & "-" & slice.cpu & ": " & slice.url)
        check slice.url.startsWith(releaseBase)
        check slice.packageId == name & "@" & version
        check slice.sha256.len == 64
        check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
        check slice.lockIdentity == "tarball:" & name & "@" & version & ":" &
          slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256

  test "one raw slice per published platform, and only those":
    for (name, _, releaseBase) in Interfaces:
      let slices = interfaceNamed(name).tarballProvisioning
      check slices.len == Published.len
      var seen = initHashSet[string]()
      for slice in slices:
        let key = slice.os & "-" & slice.cpu
        checkpoint(name & " " & key)
        check key notin seen
        seen.incl(key)
      for (os, cpu, upstream) in Published:
        checkpoint(name & " " & os & "-" & cpu)
        let hits = slices.filterIt(it.os == os and it.cpu == cpu)
        check hits.len == 1
        if hits.len == 1:
          check hits[0].url == releaseBase & upstream
          check hits[0].archiveType == "raw"
          check hits[0].stripComponents == 0

  test "the command is the package's own name on every platform":
    for (name, _, _) in Interfaces:
      let pkg = interfaceNamed(name)
      for slice in pkg.tarballProvisioning:
        checkpoint(name & " " & slice.os & "-" & slice.cpu)
        let expected = (if slice.os == "windows": name & ".exe" else: name)
        check slice.executablePath == expected
      # No Nix realization is declared for either.
      check pkg.nixProvisioning.len == 0

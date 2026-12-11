## The file-transfer tools' release-archive interfaces (croc, miniserve,
## dufs): every hand-written identity in a slice has to agree with the
## others, and croc has to be a release that carries upstream's security
## fixes for received files.
##
## A slice spells its version, platform and digest several times over -- in
## the URL, the `packageId`, the `cpu`/`os` pair and the `lockIdentity` --
## and each is typed by hand. These cases read the registered slices back and
## hold them to one shape. They say nothing about whether a digest is RIGHT;
## each module's header records how its digests were checked.

import std/[sequtils, sets, strutils, unittest]

import repro_project_dsl

import ../packages/interfaces/croc/repro as crocInterface
import ../packages/interfaces/miniserve/repro as miniserveInterface
import ../packages/interfaces/dufs/repro as dufsInterface

const Interfaces = [
  ("croc", "11.7.2", "https://github.com/schollz/croc/releases/download/v11.7.2/"),
  ("miniserve", "0.35.0", "https://github.com/svenstaro/miniserve/releases/download/v0.35.0/"),
  ("dufs", "0.47.0", "https://github.com/sigoden/dufs/releases/download/v0.47.0/"),
]

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

proc versionParts(version: string): (int, int, int) =
  let parts = version.split('.').mapIt(parseInt(it))
  doAssert parts.len == 3, "expected major.minor.patch, got " & version
  (parts[0], parts[1], parts[2])

suite "file-transfer tool interfaces":
  test "every slice's identity agrees with its URL, platform and digest":
    for (name, version, releaseBase) in Interfaces:
      let pkg = interfaceNamed(name)
      check pkg.tarballProvisioning.len > 0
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
      for slice in interfaceNamed(name).tarballProvisioning:
        checkpoint(name & " " & slice.url)
        let expected = if slice.os == "windows": name & ".exe" else: name
        check slice.executablePath == expected

  test "croc carries upstream's fixes for files received from a peer":
    # Root-scoped extraction, PAKE-bound keys and authenticated IP exchange
    # first shipped in 11.2.5, and the rejection of sensitive destination
    # paths in 11.3.6 (upstream's security record). A release before 11.3.6
    # writes received files without one or more of them.
    for slice in interfaceNamed("croc").tarballProvisioning:
      checkpoint(slice.url)
      let version = slice.packageId.split('@')[1]
      check versionParts(version) >= (11, 3, 6)

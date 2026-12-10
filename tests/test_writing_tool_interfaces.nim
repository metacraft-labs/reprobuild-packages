## The writing and publishing tools' interfaces (typst, zola, hugo, vale):
## every hand-written identity in a release-archive slice has to agree with
## the others, the way `test_lint_tool_interfaces` holds the lint tools.
##
## A slice spells its version, platform and digest several times over -- in
## the URL, the `packageId`, the `cpu`/`os` pair and the `lockIdentity` --
## and each is typed by hand. These cases read the registered slices back
## and hold them to one shape. They say nothing about whether a digest is
## RIGHT; each module's header records where its digest came from.

import std/[sequtils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

import ../packages/interfaces/typst/repro as typstInterface
import ../packages/interfaces/zola/repro as zolaInterface
import ../packages/interfaces/hugo/repro as hugoInterface
import ../packages/interfaces/vale/repro as valeInterface

const Interfaces = [
  ("typst", "0.15.1",
   "https://github.com/typst/typst/releases/download/v0.15.1/typst-x86_64-unknown-linux-musl.tar.xz",
   "tar.xz", 1),
  ("zola", "0.23.6",
   "https://github.com/getzola/zola/releases/download/v0.23.6/zola-v0.23.6-x86_64-unknown-linux-gnu.tar.gz",
   "tar.gz", 0),
  ("hugo", "0.172.0",
   "https://github.com/gohugoio/hugo/releases/download/v0.172.0/hugo_0.172.0_linux-amd64.tar.gz",
   "tar.gz", 0),
  ("vale", "3.30.0",
   "https://github.com/vale-cli/vale/releases/download/v3.30.0/vale_3.30.0_Linux_64-bit.tar.gz",
   "tar.gz", 0),
]

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "writing tool interfaces":
  test "one Linux x86_64 slice each, at the pinned release asset":
    for (name, version, url, archiveType, strip) in Interfaces:
      checkpoint(name)
      let slices = interfaceNamed(name).tarballProvisioning
      check slices.len == 1
      if slices.len == 1:
        let slice = slices[0]
        check slice.url == url
        check slice.os == "linux"
        check slice.cpu == "x86_64"
        check slice.archiveType == archiveType
        # typst wraps its payload in a `typst-<target>/` directory; the
        # others hold the executable at the archive root.
        check slice.stripComponents == strip
        check slice.detail.version == version

  test "every slice's identity agrees with its version, platform and digest":
    for (name, version, _, _, _) in Interfaces:
      for slice in interfaceNamed(name).tarballProvisioning:
        checkpoint(name & ": " & slice.url)
        check slice.packageId == name & "@" & version
        check slice.sha256.len == 64
        check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
        check slice.lockIdentity == "tarball:" & name & "@" & version & ":" &
          slice.os & "-" & slice.cpu & ":sha256:" & slice.sha256

  test "the command is the package's own name":
    for (name, _, _, _, _) in Interfaces:
      checkpoint(name)
      let pkg = interfaceNamed(name)
      for slice in pkg.tarballProvisioning:
        check slice.executablePath == name
      check pkg.nixProvisioning.len == 1
      if pkg.nixProvisioning.len == 1:
        check pkg.nixProvisioning[0].selector == "nixpkgs#" & name
        check pkg.nixProvisioning[0].executablePath == "bin/" & name
        check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

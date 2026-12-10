## The developer CLI interfaces (difftastic, tealdeer, watchexec, glow,
## lazydocker): the Nix realization each names, and the identity of each
## Linux x86_64 release-archive slice.
##
## A slice spells its version, platform and digest several times over -- in
## the URL, the `packageId`, the `cpu`/`os` pair and the `lockIdentity` --
## and each is typed by hand. These cases read the registered slices back and
## hold them to one shape. They say nothing about whether a digest is RIGHT:
## each module's header records where its digest came from.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

import ../packages/interfaces/difftastic/repro as difftasticInterface
import ../packages/interfaces/tealdeer/repro as tealdeerInterface
import ../packages/interfaces/watchexec/repro as watchexecInterface
import ../packages/interfaces/glow/repro as glowInterface
import ../packages/interfaces/lazydocker/repro as lazydockerInterface

type Expected = object
  name, command, version, url, archiveType: string
  strip: int

const Nix = [
  ("difftastic", "difft"),
  ("tealdeer", "tldr"),
  ("watchexec", "watchexec"),
  ("glow", "glow"),
  ("lazydocker", "lazydocker"),
]

const Archives = [
  Expected(name: "difftastic", command: "difft", version: "0.72.0",
    url: "https://github.com/Wilfred/difftastic/releases/download/0.72.0/" &
      "difft-0.72.0-x86_64-unknown-linux-musl.tar.gz",
    archiveType: "tar.gz", strip: 0),
  Expected(name: "tealdeer", command: "tldr", version: "1.9.1",
    url: "https://github.com/tealdeer-rs/tealdeer/releases/download/v1.9.1/" &
      "tealdeer-linux-x86_64-musl",
    archiveType: "raw", strip: 0),
  Expected(name: "glow", command: "glow", version: "3.1.0",
    url: "https://github.com/charmbracelet/glow/releases/download/v3.1.0/" &
      "glow_3.1.0_Linux_x86_64.tar.gz",
    archiveType: "tar.gz", strip: 1),
  Expected(name: "lazydocker", command: "lazydocker", version: "0.25.2",
    url: "https://github.com/jesseduffield/lazydocker/releases/download/v0.25.2/" &
      "lazydocker_0.25.2_Linux_x86_64.tar.gz",
    archiveType: "tar.gz", strip: 0),
]

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "developer CLI interfaces":
  test "each is realized from the catalog's nixpkgs pin":
    for (name, command) in Nix:
      checkpoint(name)
      let pkg = interfaceNamed(name)
      check pkg.nixProvisioning.len == 1
      check pkg.nixProvisioning[0].selector == "nixpkgs#" & name
      check pkg.nixProvisioning[0].executablePath == "bin/" & command
      check pkg.nixProvisioning[0].nixpkgsRev == CanonicalNixpkgsRev

  test "each Linux x86_64 slice agrees with its URL, version and digest":
    for want in Archives:
      checkpoint(want.name)
      let slices = interfaceNamed(want.name).tarballProvisioning
      check slices.len == 1
      if slices.len == 1:
        let slice = slices[0]
        check slice.url == want.url
        check slice.os == "linux"
        check slice.cpu == "x86_64"
        check slice.archiveType == want.archiveType
        check slice.stripComponents == want.strip
        check slice.executablePath == want.command
        check slice.packageId == want.name & "@" & want.version
        check slice.detail.version == want.version
        check slice.sha256.len == 64
        check slice.sha256.allIt(it in {'0' .. '9', 'a' .. 'f'})
        check slice.lockIdentity == "tarball:" & want.name & "@" &
          want.version & ":linux-x86_64:sha256:" & slice.sha256

  test "watchexec has no release archive until upstream publishes one":
    # Its 2.9.0 GitHub release carried no binaries when the interface was
    # written; an older release's archive would offer another version.
    check interfaceNamed("watchexec").tarballProvisioning.len == 0

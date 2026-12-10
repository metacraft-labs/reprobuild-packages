## jid -- the JSON incremental digger (simeji/jid), the `jid` command: an
## interactive terminal browser that drills into JSON read from standard
## input with jq-like queries, completing keys as they are typed.
##
## The package and its command are both `jid`.
##
## The release assets are upstream's own for 1.1.3, built by goreleaser with
## cgo off and named `jid_<os>_<arch>.zip`: a zip on every platform, for
## x86_64 and aarch64 on Linux, macOS and Windows. Each holds the bare
## executable at its root and nothing else, so nothing is stripped. The
## Linux builds are static.
##
## Version 1.1.3, the version `packages/source/jid` builds from source.
## Every archive arm declares it, so a ranged `uses:` can select them. The
## Nix realization follows the catalog's shared nixpkgs pin, which carries
## an older jid (0.7.6) with the same command-line flags; it declares no
## version, so it serves only an unranged `uses:`.
##
## Each SHA-256 below is the one upstream publishes for the asset in the
## release's `checksums.txt`, and matches the bytes downloaded on 2026-12-10,
## whose member lists were read to place `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  JidVersion = "1.1.3"
  JidBase = "https://github.com/simeji/jid/releases/download/v" &
    JidVersion & "/jid_"

package jid:
  provisioning:
    nixPackage "nixpkgs#jid", executablePath = "bin/jid",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = JidBase & "linux_amd64.zip",
      sha256 = "e3731dfbf3948113df78b4ef642c4f85b7bd6732c11f66f71489cf9152a42701",
      archiveType = "zip",
      executablePath = "jid",
      packageId = "jid@" & JidVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jid@" & JidVersion &
        ":linux-x86_64:sha256:e3731dfbf3948113df78b4ef642c4f85b7bd6732c11f66f71489cf9152a42701",
      version = JidVersion

    tarball url = JidBase & "linux_arm64.zip",
      sha256 = "ee4eb30853597c48d304b63fc6fb9e058ff2c039b296ce3506fc7b1a77a9b58b",
      archiveType = "zip",
      executablePath = "jid",
      packageId = "jid@" & JidVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:jid@" & JidVersion &
        ":linux-aarch64:sha256:ee4eb30853597c48d304b63fc6fb9e058ff2c039b296ce3506fc7b1a77a9b58b",
      version = JidVersion

    tarball url = JidBase & "darwin_amd64.zip",
      sha256 = "bc04fa1d0faeae545eff9cec176ebae437451546c149090e2877babf61ef4755",
      archiveType = "zip",
      executablePath = "jid",
      packageId = "jid@" & JidVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:jid@" & JidVersion &
        ":macos-x86_64:sha256:bc04fa1d0faeae545eff9cec176ebae437451546c149090e2877babf61ef4755",
      version = JidVersion

    tarball url = JidBase & "darwin_arm64.zip",
      sha256 = "2f63039c83581be6ac26da38fdcf1b575f15f38a128089c9642647b5fcb8b2e1",
      archiveType = "zip",
      executablePath = "jid",
      packageId = "jid@" & JidVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:jid@" & JidVersion &
        ":macos-aarch64:sha256:2f63039c83581be6ac26da38fdcf1b575f15f38a128089c9642647b5fcb8b2e1",
      version = JidVersion

    tarball url = JidBase & "windows_amd64.zip",
      sha256 = "02153d3edae1ec7bfdcfb21de5904469fac75cbbac8f6199639d31b69c8aef3b",
      archiveType = "zip",
      executablePath = "jid.exe",
      packageId = "jid@" & JidVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:jid@" & JidVersion &
        ":windows-x86_64:sha256:02153d3edae1ec7bfdcfb21de5904469fac75cbbac8f6199639d31b69c8aef3b",
      version = JidVersion

    tarball url = JidBase & "windows_arm64.zip",
      sha256 = "a19dba7ad4ca0939f1722fc29aa5b89a179fd60bfc7f8f697d619fee9c8bd07f",
      archiveType = "zip",
      executablePath = "jid.exe",
      packageId = "jid@" & JidVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:jid@" & JidVersion &
        ":windows-aarch64:sha256:a19dba7ad4ca0939f1722fc29aa5b89a179fd60bfc7f8f697d619fee9c8bd07f",
      version = JidVersion

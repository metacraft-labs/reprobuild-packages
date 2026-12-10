## oh-my-posh -- the prompt theme engine for any shell (bash, zsh, fish,
## PowerShell, nushell and others).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. A profile
## naming it is realized from the release binary for its platform below,
## otherwise from the host (PATH), or it is reported missing.
##
## Upstream ships bare executables with no archive around them, so every
## slice is `archiveType = "raw"`, and the realize step renames the download
## to the declared `executablePath`. Upstream builds them with cgo off, so
## the Linux ones are static.
##
## Version 33.4.2. Build status: not built (upstream's release binaries).
## Each SHA-256 below is taken from upstream's `checksums.txt` for the
## release. Its Ed25519 signature (`checksums.txt.sig`) verifies against the
## public key upstream embeds in the program (`src/cli/upgrade/
## public_key.pem`), and every listed file was downloaded and checked
## against it (2026-12-10).
##
## There is no from-source recipe. The Go module of this release requires
## `go 1.27.0`, newer than any `go` the catalog provides (1.26.10 at most),
## and it lives in the `src/` subdirectory, while `go_package` builds the
## module at the root of the fetched tree.
##
## `--config` takes a theme file. A bare theme name is downloaded from
## GitHub when the prompt is drawn.

import repro_project_dsl

const
  OhMyPoshVersion = "33.4.2"
  OhMyPoshBase = "https://github.com/JanDeDobbeleer/oh-my-posh/releases/" &
    "download/v" & OhMyPoshVersion & "/posh-"

package `oh-my-posh`:
  provisioning:
    tarball url = OhMyPoshBase & "windows-amd64.exe",
      sha256 = "7b1b5ad40df59c2fe39eb87edb44b335f5d006634d521ad02d17886f585c4aa4",
      archiveType = "raw",
      executablePath = "oh-my-posh.exe",
      packageId = "oh-my-posh@" & OhMyPoshVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:oh-my-posh@" & OhMyPoshVersion &
        ":windows-x86_64:sha256:7b1b5ad40df59c2fe39eb87edb44b335f5d006634d521ad02d17886f585c4aa4"

    tarball url = OhMyPoshBase & "windows-arm64.exe",
      sha256 = "dab388f1832bae1d0eb3d0d67a609ffa12e6125bd847f464dc16c5e66eefa70b",
      archiveType = "raw",
      executablePath = "oh-my-posh.exe",
      packageId = "oh-my-posh@" & OhMyPoshVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:oh-my-posh@" & OhMyPoshVersion &
        ":windows-aarch64:sha256:dab388f1832bae1d0eb3d0d67a609ffa12e6125bd847f464dc16c5e66eefa70b"

    tarball url = OhMyPoshBase & "linux-amd64",
      sha256 = "87817a0cdc77ebb8d037784bc13544966e4a3010dd4f18ebf0ebcb306e284aa2",
      archiveType = "raw",
      executablePath = "oh-my-posh",
      packageId = "oh-my-posh@" & OhMyPoshVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:oh-my-posh@" & OhMyPoshVersion &
        ":linux-x86_64:sha256:87817a0cdc77ebb8d037784bc13544966e4a3010dd4f18ebf0ebcb306e284aa2"

    tarball url = OhMyPoshBase & "linux-arm64",
      sha256 = "0b7624ee34f11d616d8d0f03a3762518d379b14e89d2d34928281975eccbd0f2",
      archiveType = "raw",
      executablePath = "oh-my-posh",
      packageId = "oh-my-posh@" & OhMyPoshVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:oh-my-posh@" & OhMyPoshVersion &
        ":linux-aarch64:sha256:0b7624ee34f11d616d8d0f03a3762518d379b14e89d2d34928281975eccbd0f2"

    tarball url = OhMyPoshBase & "darwin-amd64",
      sha256 = "fe17794faf9bcde2ac398281253ae01a58d48d677ce0900d8cdc23a23c8d43e7",
      archiveType = "raw",
      executablePath = "oh-my-posh",
      packageId = "oh-my-posh@" & OhMyPoshVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:oh-my-posh@" & OhMyPoshVersion &
        ":macos-x86_64:sha256:fe17794faf9bcde2ac398281253ae01a58d48d677ce0900d8cdc23a23c8d43e7"

    tarball url = OhMyPoshBase & "darwin-arm64",
      sha256 = "821f476b1f81863cbb53eeab17a1aff682aaadcc7293c04b80bac0c0f922398c",
      archiveType = "raw",
      executablePath = "oh-my-posh",
      packageId = "oh-my-posh@" & OhMyPoshVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:oh-my-posh@" & OhMyPoshVersion &
        ":macos-aarch64:sha256:821f476b1f81863cbb53eeab17a1aff682aaadcc7293c04b80bac0c0f922398c"

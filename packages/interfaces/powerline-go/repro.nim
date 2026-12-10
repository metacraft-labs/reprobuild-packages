## powerline-go -- a Powerline-style prompt for bash, zsh and fish, written
## in Go.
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
## Version 1.26. Build status: not built (upstream's release binaries). Each
## SHA-256 below is taken from upstream's `checksums.txt` for the release,
## which is not signed. Every listed file was downloaded and checked against
## it (2026-12-10).
##
## There is no from-source recipe. The release is not on the Go module proxy
## under its tag (`v1.26` is not a semantic version), and `go_package`
## fetches only tarballs, so the source would be GitHub's tag archive. That
## host refused the download where this definition was written, so its
## digest could not be taken from the downloaded bytes.

import repro_project_dsl

const
  PowerlineGoVersion = "1.26"
  PowerlineGoBase = "https://github.com/justjanne/powerline-go/releases/" &
    "download/v" & PowerlineGoVersion & "/powerline-go-"

package `powerline-go`:
  provisioning:
    tarball url = PowerlineGoBase & "windows-amd64.exe",
      sha256 = "c90aa3c99b1cd2f17058bd77e5414c4fe4b504954d3e9bbfd611dcfca14efa4e",
      archiveType = "raw",
      executablePath = "powerline-go.exe",
      packageId = "powerline-go@" & PowerlineGoVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:powerline-go@" & PowerlineGoVersion &
        ":windows-x86_64:sha256:c90aa3c99b1cd2f17058bd77e5414c4fe4b504954d3e9bbfd611dcfca14efa4e"

    tarball url = PowerlineGoBase & "windows-arm64.exe",
      sha256 = "fb41879d6159fd343fdad4507bec2b03ea1934f3be51445b4447b773a8c58f8f",
      archiveType = "raw",
      executablePath = "powerline-go.exe",
      packageId = "powerline-go@" & PowerlineGoVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:powerline-go@" & PowerlineGoVersion &
        ":windows-aarch64:sha256:fb41879d6159fd343fdad4507bec2b03ea1934f3be51445b4447b773a8c58f8f"

    tarball url = PowerlineGoBase & "linux-amd64",
      sha256 = "457bc954e7f8d42e8422c3de566db08ad061d447ff1d7fa2026d5e3c5243797e",
      archiveType = "raw",
      executablePath = "powerline-go",
      packageId = "powerline-go@" & PowerlineGoVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:powerline-go@" & PowerlineGoVersion &
        ":linux-x86_64:sha256:457bc954e7f8d42e8422c3de566db08ad061d447ff1d7fa2026d5e3c5243797e"

    tarball url = PowerlineGoBase & "linux-arm64",
      sha256 = "f51cd51f566e35bab7609724e83a7db1bdbc09a6fe057919ac75214c1313c3aa",
      archiveType = "raw",
      executablePath = "powerline-go",
      packageId = "powerline-go@" & PowerlineGoVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:powerline-go@" & PowerlineGoVersion &
        ":linux-aarch64:sha256:f51cd51f566e35bab7609724e83a7db1bdbc09a6fe057919ac75214c1313c3aa"

    tarball url = PowerlineGoBase & "darwin-amd64",
      sha256 = "e49dd3c7e30733243276e85f5155a71fbd71bceb5c6d6916ac904d978c7159c0",
      archiveType = "raw",
      executablePath = "powerline-go",
      packageId = "powerline-go@" & PowerlineGoVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:powerline-go@" & PowerlineGoVersion &
        ":macos-x86_64:sha256:e49dd3c7e30733243276e85f5155a71fbd71bceb5c6d6916ac904d978c7159c0"

    tarball url = PowerlineGoBase & "darwin-arm64",
      sha256 = "b6acf6c7723e858b7b718dbcc7e998313534a07f1e4a29348a0b2379552abd33",
      archiveType = "raw",
      executablePath = "powerline-go",
      packageId = "powerline-go@" & PowerlineGoVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:powerline-go@" & PowerlineGoVersion &
        ":macos-aarch64:sha256:b6acf6c7723e858b7b718dbcc7e998313534a07f1e4a29348a0b2379552abd33"

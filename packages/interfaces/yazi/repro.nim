## yazi -- the terminal file manager written in Rust, built on async I/O.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## realization follows the catalog's shared nixpkgs pin (attribute `yazi`,
## Nixpkgs' wrapper that puts its previewers on the path). The from-source
## recipe `packages/source/yazi` builds the same release.
##
## The Linux x86_64 archive is upstream's own release asset for v26.9.1, the
## static musl build `yazi-x86_64-unknown-linux-musl.zip`. It holds one
## directory of that name with `yazi`, `ya` and `completions/` in it. Upstream
## publishes no checksum file; the SHA-256 below was computed over the
## downloaded asset (2026-12-10).
##
## Previews call external programs at run time (`file`, and when present
## `jq`, `pdftoppm`, `ffmpeg`, `7z`, `fd`, `rg`, `fzf`, `zoxide`, ImageMagick,
## `chafa`, `resvg`). None of them is part of this package.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  YaziVersion = "26.9.1"
  YaziLinuxMuslSha256 =
    "9b9c39decccf8cb0ff53a7d637d38f8a79d93bbd0099f4ea9c619ef6bb392f5d"

package yazi:
  provisioning:
    nixPackage "nixpkgs#yazi", executablePath = "bin/yazi",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/sxyazi/yazi/releases/download/v" &
        YaziVersion & "/yazi-x86_64-unknown-linux-musl.zip",
      sha256 = YaziLinuxMuslSha256,
      archiveType = "zip",
      executablePath = "yazi-x86_64-unknown-linux-musl/yazi",
      packageId = "yazi@" & YaziVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:yazi@" & YaziVersion & ":linux-x86_64:sha256:" &
        YaziLinuxMuslSha256

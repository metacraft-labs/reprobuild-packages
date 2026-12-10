## websocat — netcat for WebSockets: connect, listen and relay between
## WebSocket, TCP, Unix-socket, stdio and process endpoints (vi/websocat).
##
## `packages/source/websocat` builds the same release from source.
##
## Version 1.14.2, upstream's latest stable release (its 4.0 line is still
## tagged alpha):
##
## * Nix: nixpkgs's `websocat` attribute, which the catalog's pinned
##   revision carries at 1.14.0.
## * Linux x86_64: `websocat.x86_64-unknown-linux-musl`, a bare static-pie
##   executable with no archive around it, so the slice is
##   `archiveType = "raw"` and realize names the download `websocat`. It
##   carries upstream's default features, TLS included.
##
## The SHA-256 below was computed over the executable downloaded on
## 2026-12-10, which names itself 1.14.2. Only the Linux x86_64 build is
## pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  WebsocatVersion = "1.14.2"
  WebsocatBase = "https://github.com/vi/websocat/releases/download/v" &
    WebsocatVersion & "/websocat."

package websocat:
  provisioning:
    nixPackage "nixpkgs#websocat", executablePath = "bin/websocat",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = WebsocatBase & "x86_64-unknown-linux-musl",
      sha256 = "cd26f92cb507f620e2d54fe6e126f4dc191f3eee90f2b53bccf07eac0645ec84",
      archiveType = "raw",
      executablePath = "websocat",
      packageId = "websocat@" & WebsocatVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:websocat@" & WebsocatVersion &
        ":linux-x86_64:sha256:cd26f92cb507f620e2d54fe6e126f4dc191f3eee90f2b53bccf07eac0645ec84",
      version = WebsocatVersion

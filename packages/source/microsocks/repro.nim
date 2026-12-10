## microsocks built from its upstream release tarball.
##
## microsocks is a small multithreaded SOCKS5 server: one C program with
## optional username/password authentication and IP whitelisting, used to
## tunnel a program's connections through another host.
##
## The archive is the release tarball the upstream author publishes on the
## author's own download host; the GitHub project carries tags but no
## release assets. Its SHA-256 was computed over bytes downloaded from that
## host (2026-12-10); upstream publishes no checksum file for it. The FreeBSD
## port, which fetches the same file, records the same digest.
##
## The project ships a plain Makefile and no configure step. Upstream's
## default target builds `microsocks`; `install` copies it to
## `$(DESTDIR)$(bindir)` with the bundled `install.sh`, which needs `mkdir`,
## `cat`, `chmod`, `mv` and `rm`. `prefix=/usr` replaces the Makefile's
## `/usr/local`, and `CC=gcc` names the declared compiler instead of make's
## default `cc`, which can be another compiler on the build host. The
## Makefile already compiles with `-std=c99`, the flag Spack's recipe adds.
##
## Defaults: without arguments the server listens on 0.0.0.0, port 1080,
## and asks no client for credentials, so it relays for anyone who can
## reach it. The recipe ships no service or configuration, so nothing
## listens until someone runs it; whoever does should bind it with `-i`
## (an address, or 127.0.0.1) and require credentials with `-u`/`-P`,
## optionally exempting known addresses with `-w`.
##
## Upstream fixes after 1.0.5 that this recipe does not carry, none with a
## CVE: 7e83778 and 69f004a (a connection whose thread cannot be created is
## cleaned up, then retried after a pause), c4efa32 (an interrupted write
## to the peer is retried) and 3cad85a (a poll error no longer drops
## buffered data). Nixpkgs carries none of them either.
##
## Prior art: Nixpkgs `pkgs/by-name/mi/microsocks/package.nix` (1.0.5, no
## patches or options, a hand-written install of the binary) and Spack
## `microsocks/package.py` (1.0.2, `make install prefix=...`). Neither
## exposes an option, so this recipe declares none.
##
## Build status: built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MicrosocksVersion* = "1.0.5"
  MicrosocksSourceUrl* =
    "https://ftp.barfooze.de/pub/sabotage/tarballs/microsocks-" &
      MicrosocksVersion & ".tar.xz"
  MicrosocksSourceSha256* =
    "35c9564d2a515241f7eecebad406c89d095c20cbbd6709389c2e642f57d8064d"
  MicrosocksSourceRepository* = "https://github.com/rofl0r/microsocks"
  MicrosocksMakeVars* = [
    "prefix=/usr",
    "CC=gcc",
  ]
  MicrosocksNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "mkdir",
    "cat",
    "chmod",
    "mv",
    "rm",
  ]

package microsocksSource:
  versions:
    "1.0.5":
      sourceRevision = "v" & MicrosocksVersion
      sourceUrl = MicrosocksSourceUrl
      sourceRepository = MicrosocksSourceRepository

  fetch:
    url: MicrosocksSourceUrl
    sha256: MicrosocksSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `install.sh` creates the target directory, writes the binary
    ## through a temporary file and renames it into place.
    "mkdir"
    "cat"
    "chmod"
    "mv"
    "rm"

  config:
    discard

  executable microsocks:
    ## The SOCKS5 server (`microsocks -i <listenip> -p <port>`). It listens
    ## on 0.0.0.0:1080 without authentication unless given `-i` and
    ## `-u`/`-P` (and optionally `-w`).
    discard

  build:
    setCurrentOwningPackageOverride("microsocksSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MicrosocksMakeVars,
        skipConfigure = true)
      discard pkg.executable("microsocks")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

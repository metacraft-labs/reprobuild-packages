## tinyproxy built from its upstream release tarball.
##
## tinyproxy is a light-weight HTTP/HTTPS proxy daemon: forward proxy with
## CONNECT, optional upstream proxies, reverse proxying, transparent
## proxying and URL/domain filtering, configured by one file.
##
## The archive is the release tarball attached to upstream's GitHub release.
## Its SHA-256 was computed over bytes downloaded from the release
## (2026-12-10); upstream publishes no checksum file for it. Homebrew and
## the FreeBSD port record the same digest. The release tarball carries the
## generated `configure` and both manual pages, so the build needs no
## autoreconf. Nixpkgs builds from the git tag instead and therefore runs
## autoreconf.
##
## Patches (`patches/`, applied in order with `git apply` before
## configure). The first four are the upstream fixes Nixpkgs applies to
## 1.11.3; they are on upstream's master but in no release yet:
##
##   0001  879bf844  CVE-2026-31842  "chunked" is matched case-insensitively
##   0002  09312a18  CVE-2026-55202  stricter StatHost detection
##   0003  623bfc09  CVE-2026-54387  Content-Length is dropped when chunked
##   0004  364cdb67  CVE-2026-54388  a repeated Content-Length is rejected
##
## The fifth goes beyond Nixpkgs: it is upstream's later fix to 0002, whose
## StatHost match reads past the end of a Host header shorter than the
## StatHost name, which any client can send.
##
##   0005  f714be4e  StatHost matching fixed
##
## Each file is the `git format-patch` of the upstream commit. They change
## only `src/reqs.c`, so configure is not regenerated. A stamp per patch in
## the source tree keeps a repeated configure from applying a patch twice;
## a fresh fetch replaces the tree and the stamps with it.
##
## `--sysconfdir=/etc` and `--localstatedir=/var` give the daemon its
## system paths: the default configuration is `/etc/tinyproxy/tinyproxy.conf`
## and the sample configuration names `/var/log` and `/var/run` paths. The
## manual pages are rebuilt from their `.txt` sources with `pod2man`, which
## is why perl is declared, as in Nixpkgs.
##
## Options (`config:` below), each rendered by `tinyproxyConfigureOptions`:
## `debug` is Nixpkgs' `withDebug` (`--enable-debug`, default off); the
## other five are upstream's feature switches at upstream's defaults (all
## on): `transparent`, `reverse`, `filter`, `upstream` and `xtinyproxy`.
##
## Prior art: Nixpkgs `pkgs/by-name/ti/tinyproxy/package.nix` (1.11.3).
## Spack has no tinyproxy package.
##
## Build status: built in the cloud sandbox (V2).

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TinyproxyVersion* = "1.11.3"
  TinyproxySourceUrl* =
    "https://github.com/tinyproxy/tinyproxy/releases/download/" &
      TinyproxyVersion & "/tinyproxy-" & TinyproxyVersion & ".tar.xz"
  TinyproxySourceSha256* =
    "f05644fdf1211ba13754a354bebed909b5b39371b12cce8563c46929a75bedf6"
  TinyproxySourceRepository* = "https://github.com/tinyproxy/tinyproxy"
  TinyproxyBaseConfigureOptions* = [
    "--sysconfdir=/etc",
    "--localstatedir=/var",
  ]
  TinyproxyNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "perl",
    "sed",
    "grep",
    "awk",
    "git",
  ]
  TinyproxyPatches* = [
    "0001-reqs-fix-case-sensitive-matching-of-chunked-605.patch",
    "0002-reqs-improve-stathost-detection-606.patch",
    "0003-reqs-prevent-request-smuggling-via-both-content-leng.patch",
    "0004-reqs-prevent-multiple-content-lengths-getting-emitte.patch",
    "0005-reqs-fix-stathost-matching.patch",
  ]
  # Runs from the recipe root. `GIT_CEILING_DIRECTORIES` stops git at the
  # extracted tree, so `git apply` patches it as a plain directory instead
  # of resolving paths against a repository the recipe happens to sit in.
  TinyproxyPatchCommand* =
    "(ceiling=\"$PWD\"; cd ./src && for p in " & TinyproxyPatches.join(" ") &
      "; do if [ ! -f \".repro-applied-$p\" ]; then " &
      "GIT_CEILING_DIRECTORIES=\"$ceiling\" git apply -p1 " &
      "--whitespace=nowarn \"../patches/$p\"; " &
      ": > \".repro-applied-$p\"; fi; done)"

  TinyproxyDebugConfigKey* = "package.tinyproxySource.debug"
  TinyproxyTransparentConfigKey* = "package.tinyproxySource.transparent"
  TinyproxyReverseConfigKey* = "package.tinyproxySource.reverse"
  TinyproxyFilterConfigKey* = "package.tinyproxySource.filter"
  TinyproxyUpstreamConfigKey* = "package.tinyproxySource.upstream"
  TinyproxyXTinyproxyConfigKey* = "package.tinyproxySource.xtinyproxy"

func featureSwitch(name: string; enabled: bool): string =
  (if enabled: "--enable-" else: "--disable-") & name

func tinyproxyConfigureOptions*(debug: bool = false;
                                transparent: bool = true;
                                reverse: bool = true; filter: bool = true;
                                upstream: bool = true;
                                xtinyproxy: bool = true): seq[string] =
  ## The configure options for one choice of the recipe's options. Rendered
  ## rather than written out, so the build and the tests cannot disagree.
  ## Every switch is passed explicitly, so a build does not depend on which
  ## defaults upstream's configure happens to have.
  result = @TinyproxyBaseConfigureOptions
  result.add(featureSwitch("debug", debug))
  result.add(featureSwitch("transparent", transparent))
  result.add(featureSwitch("reverse", reverse))
  result.add(featureSwitch("filter", filter))
  result.add(featureSwitch("upstream", upstream))
  result.add(featureSwitch("xtinyproxy", xtinyproxy))

proc tinyproxyRequestedConfigureOptions*(): seq[string] =
  ## The configure options for the options this build was given. Each is
  ## read through the key-only reader, so a misspelt key fails instead of
  ## quietly answering with a default.
  tinyproxyConfigureOptions(
    debug = readConfigurable[bool](TinyproxyDebugConfigKey),
    transparent = readConfigurable[bool](TinyproxyTransparentConfigKey),
    reverse = readConfigurable[bool](TinyproxyReverseConfigKey),
    filter = readConfigurable[bool](TinyproxyFilterConfigKey),
    upstream = readConfigurable[bool](TinyproxyUpstreamConfigKey),
    xtinyproxy = readConfigurable[bool](TinyproxyXTinyproxyConfigKey))

package tinyproxySource:
  versions:
    "1.11.3":
      sourceRevision = TinyproxyVersion
      sourceUrl = TinyproxySourceUrl
      sourceRepository = TinyproxySourceRepository

  fetch:
    url: TinyproxySourceUrl
    sha256: TinyproxySourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `pod2man` rebuilds `tinyproxy.8` and `tinyproxy.conf.5` from the
    ## `.txt` files configure generates.
    "perl"
    ## Configure probes, and the `sed` that writes the sample configuration.
    "sed"
    "grep"
    ## `config.status` writes the Makefiles with awk.
    "awk"
    ## `git apply` applies the patches in `patches/`.
    "git"

  config:
    ## Debugging support code (`--enable-debug`); Nixpkgs' `withDebug`.
    debug: bool = false
    ## Transparent proxying (`--enable-transparent`).
    transparent: bool = true
    ## Reverse proxying (`--enable-reverse`).
    reverse: bool = true
    ## Domain and URL filtering (`--enable-filter`).
    filter: bool = true
    ## Connecting through upstream proxies (`--enable-upstream`).
    upstream: bool = true
    ## The `X-Tinyproxy` header carrying the client's address
    ## (`--enable-xtinyproxy`).
    xtinyproxy: bool = true

  executable tinyproxy:
    ## The proxy daemon (`tinyproxy -d -c <config>` runs it in the
    ## foreground).
    discard

  build:
    setCurrentOwningPackageOverride("tinyproxySource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = tinyproxyRequestedConfigureOptions(),
        srcPatches = @[TinyproxyPatchCommand])
      discard pkg.executable("tinyproxy")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

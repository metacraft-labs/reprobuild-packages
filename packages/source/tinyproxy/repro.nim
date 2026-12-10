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
## configure). Each is upstream's commit as `git format-patch` writes it,
## and its `From` line names that commit, so `git show` in an upstream clone
## reproduces it. All are on upstream's master; no release has them yet.
## `TinyproxyPatchSet` below lists the same files, commits and CVEs.
##
##   0001  879bf844  CVE-2026-31842   "chunked" is matched case-insensitively
##   0002  09312a18  CVE-2026-55202   stricter StatHost detection
##   0003  623bfc09  CVE-2026-54387   Content-Length is dropped when chunked
##   0004  364cdb67  CVE-2026-54388   a repeated Content-Length is rejected
##   0005  f714be4e  -                0002's StatHost match no longer reads
##                                    past the end of a short Host header
##   0006  969852cc  CVE-2026-3945    a negative chunk size is rejected
##   0007  bb7edc47  CVE-2026-3945    a chunk size above 0x0fffffff is
##                                    rejected, so `chunklen+2` cannot wrap
##   0008  7bc33a7d  -                a malformed Transfer-Encoding, or one
##                                    where chunked is not last, is refused
##   0009  5a522b6b  -                "Content-Length :" no longer slips past
##                                    the duplicate-header checks
##   0010  3991ac8f  CVE-2026-125371  hostname ACL entries match the whole
##                                    name, not its trailing characters
##   0011  f2e38a96  -                a Connection header cannot remove
##                                    Content-Length or Transfer-Encoding
##   0012  ec0745d0  -                Proxy-Connection is honoured without
##                                    a Connection header
##   0013  fd1645d2  -                URLs with an empty host are refused
##                                    (a `debug` build aborted on them)
##   0014  9fac062a  -                CIDR `upstream` rules no longer read
##                                    an uninitialized address for hostnames
##
## 0001-0004 are the fixes Nixpkgs applies to 1.11.3. For CVE-2026-54387
## NVD names ff45d3b, the pull-request copy of 623bfc09 with the same diff.
## 0007 is backported: since e77570a, upstream calls `pull_client_data()`
## with two arguments, so one context line differs. Its changed lines are
## upstream's, as the note in the patch says. The patches without a CVE are
## upstream's later request-smuggling fixes (0008, 0009, 0011, 0012) and
## small fixes to code this recipe builds (0005, 0013, 0014).
##
## With these, every CVE recorded against 1.11.3 as of 2026-12-10 is fixed:
## CVE-2026-3945, -31842, -54387, -54388, -55202 and -125371. Earlier CVEs,
## up to CVE-2025-63938, are fixed in the 1.11.3 release itself. Not carried
## are upstream fixes without a CVE that rework more than they fix here:
## e77570a (socket timeouts, a 100-line change), 35aa584 (lets
## `.example.com` admit `example.com` too, widening what an ACL allows), and
## fixes for leaks, idle CPU load and filter reloads.
##
## The patches change only C sources under `src/`, so configure is not
## regenerated. A stamp per patch in the source tree keeps a repeated
## configure from applying a patch twice; a fresh fetch replaces the tree
## and the stamps with it.
##
## `tests/verify_security_fixes.py` exercises a build: it runs the daemon
## on loopback and requires malformed chunk sizes to end the connection
## (CVE-2026-3945) and `Allow calhost` to refuse a client that resolves to
## `localhost` (CVE-2026-125371). Run it after `repro build`:
##
##   python3 packages/source/tinyproxy/tests/verify_security_fixes.py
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
  # The patches in the order they are applied: the file under `patches/`,
  # the upstream commit its `From` line names, and the CVE it fixes ("" for
  # a fix without one).
  TinyproxyPatchSet*: array[14, tuple[file, commit, cve: string]] = [
    ("0001-reqs-fix-case-sensitive-matching-of-chunked-605.patch",
      "879bf844abffa0bf5fae6aff0c73179024dd9f98", "CVE-2026-31842"),
    ("0002-reqs-improve-stathost-detection-606.patch",
      "09312a185ae25cc486b4ff5987638a7917a48bce", "CVE-2026-55202"),
    ("0003-reqs-prevent-request-smuggling-via-both-content-leng.patch",
      "623bfc093df009296f0b85d40bc677ef9d5c09bb", "CVE-2026-54387"),
    ("0004-reqs-prevent-multiple-content-lengths-getting-emitte.patch",
      "364cdb67e0ea00a8e4a7037e2693e0711e816adb", "CVE-2026-54388"),
    ("0005-reqs-fix-stathost-matching.patch",
      "f714be4ea5b6022c02fae19dbf1ea1b3c600bdf6", ""),
    ("0006-reqs-check-negative-length-values-when-reading-chunk.patch",
      "969852ccdb1d19d7ed302f0e1d324661be641e0a", "CVE-2026-3945"),
    ("0007-reqs-prevent-potential-int-overflow-when-parsing-chu.patch",
      "bb7edc4778041b3bc8ad7fca448b67d98039cc7d", "CVE-2026-3945"),
    ("0008-sanitize-transfer-encoding-and-reject-malformed-chun.patch",
      "7bc33a7d0f65ceeaea861e71724df30d53d90d3b", ""),
    ("0009-reqs-remove-trailing-whitespace-from-header-names-62.patch",
      "5a522b6bc79d78a590db2d545464f99ac33457f0", ""),
    ("0010-acl-use-hostspec-parser-to-disallow-suffix-hostname-.patch",
      "3991ac8f98c6a9f05b3265018b812dbf2ca92c28", "CVE-2026-125371"),
    ("0011-reqs-don-t-let-Connection-header-remove-message-fram.patch",
      "f2e38a96cbb30dc6760aab6fb549c47bb17df88d", ""),
    ("0012-reqs-process-Proxy-Connection-even-without-a-Connect.patch",
      "ec0745d0a8cb71417fd823290f3cad6dc4fa7f49", ""),
    ("0013-reqs-reject-URLs-with-an-empty-host.patch",
      "fd1645d22204d07b2b460515f2ae48661bbd4621", ""),
    ("0014-hostspec-fix-CIDR-upstream-rules-matching-hostnames.patch",
      "9fac062a5d2ccf8bba19ff4ea73f9997627653c8", ""),
  ]
  # The one patch whose diff is adapted to 1.11.3 (see the header).
  TinyproxyBackportedPatches* = [
    "0007-reqs-prevent-potential-int-overflow-when-parsing-chu.patch",
  ]

func patchFiles(patches: openArray[tuple[file, commit, cve: string]]):
    seq[string] =
  for patch in patches:
    result.add(patch.file)

const
  TinyproxyPatches* = patchFiles(TinyproxyPatchSet)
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

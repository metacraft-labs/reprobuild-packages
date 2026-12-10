## `git` built from the upstream 2.56.1 release source distribution.
##
## A source realization of the `git` package `repro_dsl_stdlib` declares.
## It links the catalog's `curl` (the `https://` transport), `expat`
## (WebDAV push), `openssl` (`imap-send`), `zlib` (object storage) and
## `pcre2` (`grep -P`, through the `pcre2` option).
##
## ## Where the digest comes from
##
## kernel.org publishes a PGP-signed `sha256sums.asc` for the directory
## the tarball is in; the digest below is the one it lists for
## `git-2.56.1.tar.xz`, and the downloaded bytes hash to it. nixpkgs pins
## the same digest for the same file.
##
## Build status: built in the cloud sandbox (V2).
##
## ## What the version pins
##
## 2.56.1, the current maintenance release. The standard library's Windows
## realization pins Git for Windows 2.54.0; 2.54.1 and 2.56.1 carry the
## fixes for CVE-2026-111760, CVE-2026-113408, CVE-2026-114466,
## CVE-2026-114467, CVE-2026-114469 and CVE-2026-105437 (see
## `Documentation/RelNotes/2.54.1.adoc` in the tarball).
##
## ## How it is built
##
## With git's own Makefile and every choice a make variable below. git's
## `configure` is optional (its `INSTALL` says so): it only probes the
## build machine and writes `config.mak.autogen`, and the Makefile's Linux
## defaults are already what this recipe wants, so it is not run and
## nothing is probed. The source tree is copied into the build directory
## first, because git's Makefile builds in the directory it lives in.
##
## The libraries are on by default in the Makefile and nothing here turns
## them off, so a missing one fails the build instead of producing a git
## without `https://`. `CURL_LDFLAGS` names libcurl directly: otherwise
## the Makefile asks `curl-config`, and a `curl-config` from the build
## machine would answer with the build machine's library path.
##
## ## Prior art, and where this differs
##
## nixpkgs (`pkgs/by-name/gi/git/package.nix`) and Spack's builtin `git`
## package both link curl, expat, openssl, zlib and pcre2, as here (nixpkgs
## links zlib-ng; this catalog has zlib). Both run `configure` first:
## nixpkgs pins `curl-config` for it, Spack passes each library's prefix.
## The `pcre2` option mirrors nixpkgs' `withpcre2`, on by default in both.
##
## What is not built, and why:
##
## * Perl (`NO_PERL`): Spack's `perl` and nixpkgs' `perlSupport` default
##   on. The commands that need it (`send-email`, `svn`, `cvsimport`,
##   `archimport`) also need Perl modules this catalog does not package.
## * Gettext (`NO_GETTEXT`): Spack's `nls` defaults on; this catalog builds
##   its command-line tools without native language support.
## * Tcl/Tk (`NO_TCLTK`): off in Spack too (`tcltk`).
## * Python (`NO_PYTHON`): only `git p4` uses it.
## * Rust (`NO_RUST`): 2.55 turned Rust code on by default; Spack turns it
##   off the same way, and nixpkgs enables it only where Rust builds.
## * Manual pages: Spack's `man` builds them with asciidoc, which this
##   catalog does not have.
##
## nixpkgs' patches are not applied: they fix the documentation build,
## the gettext, `sendmail` and `ssh` lookups for a Nix store layout, and a
## test, none of which this build reaches. Its `-lgcc_s` link exists so
## `pthread_cancel()` finds `libgcc_s` in a Nix store; glibc finds it in
## the standard library path on its own.
##
## Two install choices differ from both: `SKIP_DASHED_BUILT_INS` installs
## only the dashed commands a remote side runs by name (`git-upload-pack`
## and the like) instead of ~150 links to one binary, and `RUNTIME_PREFIX`
## makes git find `libexec/git-core` relative to its own binary, so a
## relocated install never runs another git's helpers from `/usr`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitVersion* = "2.56.1"
  GitSourceUrl* =
    "https://cdn.kernel.org/pub/software/scm/git/git-" & GitVersion &
    ".tar.xz"
  GitSourceSha256* =
    "f0b0bf89264b9bd2e1c640363e7529643989da76281600473c50745cd34a607f"

  GitPcre2ConfigKey* = "package.gitSource.pcre2"
    ## The key of the `pcre2` option the `config:` block declares.

  GitBaseMakeVars* = [
    "prefix=/usr",
    # The Makefile derives this from `prefix=/usr`; nixpkgs passes it too.
    "sysconfdir=/etc",
    # libcurl directly, not `curl-config --libs`; see the header.
    "CURL_LDFLAGS=-lcurl",
    # The Makefile otherwise decides this by asking `curl-config` for the
    # curl version; the catalog's curl is new enough.
    "USE_CURL_FOR_IMAP_SEND=YesPlease",
    "NO_PERL=YesPlease",
    "NO_PYTHON=YesPlease",
    "NO_TCLTK=YesPlease",
    "NO_GETTEXT=YesPlease",
    "NO_RUST=YesPlease",
    "INSTALL_SYMLINKS=YesPlease",
    "SKIP_DASHED_BUILT_INS=YesPlease",
    "RUNTIME_PREFIX=YesPlease",
  ]

func gitMakeVars*(pcre2: bool = true): seq[string] =
  ## The make variables for one setting of the `pcre2` option. A pure
  ## function, so the build and the tests render the same flags. They are
  ## command-line assignments, which win over anything the Makefile or
  ## `config.mak.uname` assigns.
  result = @GitBaseMakeVars
  result.add(if pcre2: "USE_LIBPCRE2=YesPlease" else: "USE_LIBPCRE2=")

proc gitPcre2Requested*(): bool =
  ## The `pcre2` option as this build sees it: `true` unless overridden.
  readConfigurable[bool](GitPcre2ConfigKey)

package gitSource:
  versions:
    "2.56.1":
      sourceRevision = "v" & GitVersion
      sourceUrl = GitSourceUrl
      sourceRepository = "https://git.kernel.org/pub/scm/git/git.git"

  fetch:
    url: GitSourceUrl
    sha256: GitSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "xz"
    # The generators the Makefile runs (`GIT-VERSION-GEN`,
    # `generate-cmdlist.sh`, ...) and its install rules.
    "sed"
    "grep"
    "awk"
    "cmp"
    "cat"
    "tr"
    "ln"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    "curl"
    "expat"
    "openssl"
    "pcre2"
    "zlib"

  config:
    ## Perl-compatible regular expressions for `git grep -P` and
    ## `--perl-regexp`, through libpcre2. On by default, as nixpkgs'
    ## `withpcre2`. `pcre2` stays a dependency either way: a dependency
    ## list cannot depend on an option.
    pcre2: bool = true

  executable git:
    discard

  build:
    setCurrentOwningPackageOverride("gitSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = gitMakeVars(pcre2 = gitPcre2Requested()))
      discard pkg.executable("git")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "curl"
    "expat"
    "openssl"
    "pcre2"
    "zlib"

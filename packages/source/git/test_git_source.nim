## The `git` from-source recipe.
##
## What these cases guard: the pinned release archive and its published
## digest, that the recipe realizes the command the standard library's
## `git` package names, that every library git can link is declared and
## none is silently dropped, and the `pcre2` option's default and
## renderings.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
# The canonical `git` package this recipe realizes from source.
import repro_dsl_stdlib/packages/git as gitInterface

import ./repro

suite "gitSource dependency contract":
  test "pins the upstream 2.56.1 release source distribution":
    let versions = registeredVersions("gitSource")
    check versions.len == 1
    check versions[0].version == GitVersion
    check versions[0].sourceRevision == "v2.56.1"
    check versions[0].sourceUrl == GitSourceUrl
    check versions[0].sourceRepository ==
      "https://git.kernel.org/pub/scm/git/git.git"

    let fetch = registeredFetchSpec("gitSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://cdn.kernel.org/pub/software/scm/git/git-2.56.1.tar.xz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex == GitSourceSha256
    check fetch.extractStrip == 1

  test "exports the git command":
    let artifacts = registeredArtifacts("gitSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "git"
    check artifacts[0].kind == dakExecutable

  test "publishes the command the standard library's git package names":
    # Selecting this realization instead of the Nix or archive ones must
    # leave a consumer's `repro.nim` unchanged, so all name one command.
    let canonical = registeredPackages().filterIt(it.packageName == "git")
    require canonical.len == 1
    var commands: seq[string]
    for slice in canonical[0].nixProvisioning:
      commands.add(slice.executablePath.extractFilename.changeFileExt(""))
    for slice in canonical[0].tarballProvisioning:
      # The Windows archives spell the path with backslashes.
      let path = slice.executablePath.replace('\\', '/')
      commands.add(path.extractFilename.changeFileExt(""))
    check commands.len > 0
    for command in commands:
      check command == registeredArtifacts("gitSource")[0].artifactName

  test "links every library it can use, and declares each of them":
    let libraries = ["curl", "expat", "openssl", "pcre2", "zlib"]
    check registeredBuildDeps("gitSource") == @libraries
    check registeredRuntimeDeps("gitSource") == @libraries
    # Nothing turns a library off, so a missing one fails the build.
    for variable in gitMakeVars():
      for library in ["NO_CURL", "NO_EXPAT", "NO_OPENSSL", "NO_ZLIB"]:
        check not variable.startsWith(library & "=")

  test "never asks curl-config":
    # A `curl-config` from the build machine would answer with the build
    # machine's library path.
    let vars = gitMakeVars()
    check "CURL_LDFLAGS=-lcurl" in vars
    check "USE_CURL_FOR_IMAP_SEND=YesPlease" in vars

  test "builds with the Makefile alone":
    let nativeDeps = registeredNativeBuildDeps("gitSource")
    for tool in ["gcc", "make", "sh", "curl", "sha256sum", "tar", "xz",
                 "sed", "grep", "cp", "patchelf"]:
      check nativeDeps.anyIt(it.startsWith(tool))
    for absent in ["autoconf", "automake", "autoreconf", "perl", "python",
                   "asciidoc", "msgfmt", "gettext", "cargo", "rustc", "tcl",
                   "tk"]:
      check not nativeDeps.anyIt(it.startsWith(absent))
    let vars = gitMakeVars()
    for variable in ["NO_PERL=YesPlease", "NO_PYTHON=YesPlease",
                     "NO_TCLTK=YesPlease", "NO_GETTEXT=YesPlease",
                     "NO_RUST=YesPlease"]:
      check variable in vars

  test "installs a relocatable tree under /usr":
    let vars = gitMakeVars()
    check "prefix=/usr" in vars
    check "sysconfdir=/etc" in vars
    check "RUNTIME_PREFIX=YesPlease" in vars
    check "SKIP_DASHED_BUILT_INS=YesPlease" in vars
    check "INSTALL_SYMLINKS=YesPlease" in vars

suite "gitSource pcre2 option":
  test "is registered and on by default, as nixpkgs' withpcre2":
    check GitPcre2ConfigKey in registeredConfigKeys()
    check readConfigurable[bool](GitPcre2ConfigKey)
    check gitPcre2Requested()

  test "the default rendering links libpcre2":
    let vars = gitMakeVars()
    check vars == gitMakeVars(pcre2 = true)
    check vars[^1] == "USE_LIBPCRE2=YesPlease"

  test "turning it off clears USE_LIBPCRE2 and changes nothing else":
    let vars = gitMakeVars(pcre2 = false)
    check vars[^1] == "USE_LIBPCRE2="
    check vars[0 ..< vars.len - 1] == gitMakeVars()[0 ..< vars.len - 1]

## git-crypt from source: transparent file encryption in git.
##
## Version 0.8.0, the latest stable release, from upstream's own download
## page. Upstream publishes no checksum file for the tarball, so the SHA-256
## below was computed over the bytes downloaded on 2026-12-10.
##
## Build status: not built. Its patch, make and install steps were replayed
## by hand on 2026-12-10 against the host's OpenSSL 3: `git-crypt --version`
## reported 0.8.0, and `git-crypt init` wrote `git-crypt smudge` as the
## filter command.
##
## git-crypt has no configure step: its Makefile compiles nine C++ files and
## links them against OpenSSL's libcrypto. The build follows Nixpkgs
## (`pkgs/by-name/gi/git-crypt`); Spack has no git-crypt package.
##
## * `OPENSSL_API_COMPAT=0x30000000L`, as Nixpkgs passes it, so OpenSSL 3
##   accepts the 1.1 API git-crypt still calls (upstream issue 232).
## * The same source patch Nixpkgs applies: `git-crypt init` and `unlock`
##   write the filter command into `.git/config` as plain `git-crypt`, found
##   on PATH, instead of the absolute path of the running executable. An
##   absolute path would name one realization's install directory and break
##   every repository the moment that directory is replaced by an upgrade.
## * The manual page is not built (`ENABLE_MAN=no`, upstream's default).
##   Building it needs xsltproc and the DocBook XSL stylesheets, which the
##   catalog does not carry; Nixpkgs builds it with both.
##
## git and gpg are runtime dependencies: git-crypt runs `git` for every
## command and `gpg` for the GPG-key mode. Nixpkgs puts both on the
## wrapper's PATH; here they are declared, and found on PATH.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitCryptVersion* = "0.8.0"
  GitCryptUrl* = "https://www.agwa.name/projects/git-crypt/downloads/git-crypt-" &
    GitCryptVersion & ".tar.gz"
  GitCryptSha256* =
    "540d424f87bed7994a4551a8c24b16e50d3248a5b7c3fd8ceffe94bfd4af0ad9"
  GitCryptMakeVars* = @[
    "PREFIX=/usr",
    "ENABLE_MAN=no",
    # Upstream's default flags, `-std=c++11` (which its Makefile appends to
    # CXXFLAGS and a command-line assignment would drop), and the OpenSSL
    # API level.
    "CXXFLAGS=-Wall -pedantic -Wno-long-long -O2 -std=c++11 " &
      "-DOPENSSL_API_COMPAT=0x30000000L",
  ]
  GitCryptFilterPathPatch* =
    "sed -i 's/(escape_shell_arg(our_exe_path()))/= \"git-crypt\"/' " &
    "./src/commands.cpp && grep -q '= \"git-crypt\"' ./src/commands.cpp"

package gitCryptSource:
  versions:
    "0.8.0":
      sourceRevision = GitCryptVersion
      sourceUrl = GitCryptUrl
      sourceRepository = "https://github.com/AGWA/git-crypt.git"

  fetch:
    url: "https://www.agwa.name/projects/git-crypt/downloads/git-crypt-0.8.0.tar.gz"
    sha256: "540d424f87bed7994a4551a8c24b16e50d3248a5b7c3fd8ceffe94bfd4af0ad9"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    "sed"
    "grep"
    "coreutils"

  buildDeps:
    "openssl >=3.0"

  config:
    discard

  executable `git-crypt`:
    discard

  build:
    setCurrentOwningPackageOverride("gitCryptSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = GitCryptMakeVars,
        srcPatches = @[GitCryptFilterPathPatch])
      discard pkg.executable("git-crypt")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
    "git"
    "gnupg"

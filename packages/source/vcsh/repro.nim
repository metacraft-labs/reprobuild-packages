## vcsh from source: Version Control System for `$HOME`. Each set of
## dotfiles is its own git repository (bare, under
## `$XDG_CONFIG_HOME/vcsh/repo.d`) whose work tree is `$HOME`, so several
## repositories can share one home directory; `vcsh <repo> <git command>`
## runs git against one of them.
##
## * Source: upstream's release archive
##   https://github.com/RichiH/vcsh/releases/download/v2.0.10/vcsh-2.0.10.tar.zst
##   (2.0.10, the latest release; the signed tag v2.0.10 names commit
##   b981fdd628cc3f91159a887d50135793e2d77fe4).
## * sha256: from upstream's `vcsh-2.0.10.sha256.txt` for the release; the
##   downloaded archive matches it and its detached GPG signature verified.
##   Homebrew pins the same digest. Of the archive formats upstream publishes
##   (`.tar.zst` and `.zip`) this is the one the source fetch unpacks.
## * Build: the release's generated `configure` and Makefile, out of tree;
##   vcsh is one POSIX shell script generated from `vcsh.in`. The man page
##   is prebuilt, so ronn does not run, and the dist leaves the tests off.
##   `make install` installs the script, the man page, the docs and licenses,
##   the sample hooks and the bash and zsh completions (`share/bash-completion/
##   completions/vcsh`, `share/zsh/site-functions/_vcsh`).
## * Tool names: configure writes the absolute paths of the build host's
##   `git`, `sed`, `grep`, `comm` and `wc` into the script; the recipe sets
##   them to the bare names (as upstream's own standalone preset and Homebrew
##   do), so the installed script finds them on PATH. `CONFIG_SHELL=/bin/sh`
##   pins its shebang the same way (`#!@SHELL@`). `CMP=cmp` is preset for a
##   different reason: configure decides that it builds a release by looking
##   for `.tarball-version` in the build directory instead of the source
##   directory, so out of tree it takes the release for a bare source
##   archive and stops unless it finds `cmp`. The Makefile reads
##   `$(srcdir)/.tarball-version` and never runs `cmp` for a release, so the
##   preset stands in for a build dependency nothing would use.
## * Runtime: POSIX `sh`, `git`, `sed`, `grep` and the coreutils commands
##   (`comm`, `wc`, `mktemp`, `sort`, `mv`, `rm`, ...).
## * Prior art: Nixpkgs `pkgs/by-name/vc/vcsh/package.nix` at
##   f13cc2263db2091fb4650f8029eb334455cbde33 (2.0.10 from the `.zip`;
##   `autoreconfHook`, pkg-config and git at build time, completions
##   installed; no override flags) and Spack `vcsh/package.py` in
##   spack-packages 6421b5b7866b8e356568a1fa2b7f83634cb27cb6 (1.x releases
##   only, `depends_on("git", type="run")`, no variants). This recipe does
##   not regenerate the build system: an out-of-tree build of the release
##   does not need it. Neither exposes a build option, so this recipe
##   declares none.
## * Tests: upstream's test suite needs `prove` with Shell::Command and
##   Test::Most, which the catalog does not provide; it is not run.
## * Verification: built in the cloud sandbox (V2), with `repro build` and
##   the host's GNU make 4.4.1 on PATH; the build-output test then created
##   a repository with `vcsh init`, committed a fixture file to it and
##   listed it, with the host's git 2.53.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  VcshVersion* = "2.0.10"
  VcshCommit* = "b981fdd628cc3f91159a887d50135793e2d77fe4"
    ## The commit the signed tag `v2.0.10` names.
  VcshSourceUrl* =
    "https://github.com/RichiH/vcsh/releases/download/v2.0.10/vcsh-2.0.10.tar.zst"
  VcshSourceSha256* =
    "6ed8f4eee683f2cc8f885b31196fdc3b333f86ebc3110ecd1bcd60dfac64c0b4"
  VcshSourceRepository* = "https://github.com/RichiH/vcsh.git"
  VcshConfigureOptions* = [
    "GIT=git",
    "SED=sed",
    "GREP=grep",
    "COMM=comm",
    "WC=wc",
    "CMP=cmp",
  ]
  VcshConfigShell* = "/bin/sh"

package vcshSource:
  versions:
    "2.0.10":
      sourceRevision = "v" & VcshVersion
      sourceUrl = VcshSourceUrl
      sourceRepository = VcshSourceRepository

  fetch:
    url: "https://github.com/RichiH/vcsh/releases/download/v2.0.10/vcsh-2.0.10.tar.zst"
    sha256: "6ed8f4eee683f2cc8f885b31196fdc3b333f86ebc3110ecd1bcd60dfac64c0b4"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "sed"
    "grep"
    "awk"

  config:
    discard

  executable vcsh:
    discard

  build:
    setCurrentOwningPackageOverride("vcshSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @VcshConfigureOptions,
        extraEnv = @[("CONFIG_SHELL", VcshConfigShell)])
      discard pkg.executable("vcsh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sh"
    "git"
    "sed"
    "grep"
    "coreutils"

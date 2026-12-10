## git-filter-repo from source: fast rewriting of git history, the
## replacement git itself recommends for `git filter-branch`.
##
## Version 2.47.0, the latest stable release, from upstream's release
## tarball. Upstream publishes no checksum file; the SHA-256 below was
## computed over the bytes downloaded on 2026-12-10 and is the same digest
## Spack records for this version.
##
## Build status: not built. Its `repro_install` step was replayed by hand on
## 2026-12-10: `git filter-repo --version` ran and removed a path from a test
## repository.
##
## git-filter-repo is one Python script. Nothing is compiled: upstream's
## Makefile `build` target only prints that. The release tarball also
## carries the generated manual page, so the install is what Spack's
## `git-filter-repo` package does: the script into `bin/` and
## `Documentation/man1/git-filter-repo.1` into `share/man/man1/`. git finds
## `git filter-repo` as `git-filter-repo` on PATH.
##
## Upstream's own `install` target is not used: it fetches the manual page
## from a `docs` branch with `git show`, and installs into git's exec-path
## and a hard-coded `python3.6/site-packages`.
##
## Two deviations from the prior art, both deliberate:
##
## * Spack rewrites the `#!/usr/bin/env python3` line to the absolute path
##   of its Python. This recipe keeps upstream's line: an absolute path
##   would name one realization's install directory, and the script would
##   stop working when an upgrade replaces it.
## * Nixpkgs installs the PyPI distribution, which also makes
##   `git_filter_repo` importable as a Python module. This recipe installs
##   the command only, as Spack does; the module is a library use the
##   catalog has no consumer for.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitFilterRepoVersion* = "2.47.0"
  GitFilterRepoUrl* =
    "https://github.com/newren/git-filter-repo/releases/download/v" &
    GitFilterRepoVersion & "/git-filter-repo-" & GitFilterRepoVersion &
    ".tar.xz"
  GitFilterRepoSha256* =
    "4662cbe5918196a9f1b5b3e1211a32e61cff1812419c21df4f47c5439f09e902"
  GitFilterRepoInstallRule* =
    "printf '\\n.PHONY: repro_install\\n" &
    "repro_install:\\n" &
    "\\tmkdir -p \"$(DESTDIR)/usr/bin\" \"$(DESTDIR)/usr/share/man/man1\"\\n" &
    "\\tcp git-filter-repo \"$(DESTDIR)/usr/bin/git-filter-repo\"\\n" &
    "\\tchmod 0755 \"$(DESTDIR)/usr/bin/git-filter-repo\"\\n" &
    "\\tcp Documentation/man1/git-filter-repo.1 " &
    "\"$(DESTDIR)/usr/share/man/man1/git-filter-repo.1\"\\n" &
    "' >> ./src/Makefile"

package gitFilterRepoSource:
  versions:
    "2.47.0":
      sourceRevision = "v" & GitFilterRepoVersion
      sourceUrl = GitFilterRepoUrl
      sourceRepository = "https://github.com/newren/git-filter-repo.git"

  fetch:
    url: "https://github.com/newren/git-filter-repo/releases/download/v2.47.0/git-filter-repo-2.47.0.tar.xz"
    sha256: "4662cbe5918196a9f1b5b3e1211a32e61cff1812419c21df4f47c5439f09e902"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "xz"
    "mkdir"
    "cp"
    "chmod"

  config:
    discard

  executable `git-filter-repo`:
    discard

  build:
    setCurrentOwningPackageOverride("gitFilterRepoSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @[GitFilterRepoInstallRule])
      discard pkg.executable("git-filter-repo")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Spack's lower bounds: Python 3.6 for 2.47, git 2.22.
    "python3 >=3.6"
    "git >=2.22"

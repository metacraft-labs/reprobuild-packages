## git-revise from source: the pure-Python `gitrevise` package and a
## `git-revise` command that git runs as `git revise`.
##
## Version 0.8.0, upstream's source distribution on PyPI (uploaded
## 2026-02-22; the git tag is `v0.8.0`). The SHA-256 below is the digest PyPI
## publishes for that file, which is upstream's published checksum; the file
## downloaded here (2026-12-10) matched it, and Homebrew pins the same digest.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Why no Python build backend runs
##
## 0.8.0 builds its wheel with hatchling (`[build-system] requires =
## ["hatchling"]`); releases up to 0.7.0 used setuptools. The catalog has no
## hatchling, and what hatchling makes from this sdist is small and fully
## known: the `gitrevise` package and a `git-revise` console script for
## `gitrevise.tui:main`. The package is pure Python, imports only the
## standard library (`typing_extensions` only under `TYPE_CHECKING`), reads
## no package data and never its own distribution metadata (the version is
## the `__version__` string in `gitrevise/__init__.py`). So the recipe
## installs those files directly, the way the meson recipe installs
## `mesonbuild`, and runs no setuptools or hatchling at all: neither would
## add anything to the installed tree. The sdist carries no man page
## (`git-revise.1` exists only in the git tag), so none is installed, as
## with a pip or Homebrew install of the same sdist.
##
## The launcher is a Python script, like the console script pip would
## write. It puts the installed package root first on `sys.path`, found
## from its own real path, so it works through a profile symlink and is not
## shadowed by a `gitrevise` directory in the repository it runs in (a
## `python3 -m gitrevise` launcher would search the current directory
## first).
##
## ## Prior art
##
## nixpkgs `pkgs/development/python-modules/git-revise/default.nix`
## (0.8.0 from the GitHub tag, `pyproject = true`, build system hatchling,
## no dependencies, no patches and no override arguments; the tests need
## git, openssh and gnupg). Spack does not package it.

import repro_project_dsl

const
  GitReviseVersion* = "0.8.0"
  GitReviseSourceUrl* =
    "https://files.pythonhosted.org/packages/b7/51/771e8ecd76847a6e822d40e070604eb3d916bf25f73b369417a9789103d5/git_revise-0.8.0.tar.gz"
  GitReviseSourceHash* =
    "3239b1809cd659b33f6f323d3bfca5c7e3a9eb2eace223cf63b346f91c8c831c"
  GitReviseSourceRepository* = "https://github.com/mystor/git-revise"
  GitReviseModuleRoot* = "share/python-modules"
  GitReviseNativeBuildDeps* = [
    "python3 >=3.8",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  GitReviseRuntimeDeps* = [
    "python3 >=3.8",
    "git",
  ]
  GitReviseLauncherLines* = [
    "#!/usr/bin/env python3",
    "import os, sys",
    "sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), os.pardir, \"share\", \"python-modules\"))",
    "from gitrevise.tui import main",
    "sys.exit(main())",
  ]
    ## The installed `bin/git-revise`. Every line is free of single quotes,
    ## so the build writes each one as a single-quoted `printf` argument.

proc launcherCommand(): string =
  result = "printf '%s\\n'"
  for line in GitReviseLauncherLines:
    result.add(" '" & line & "'")
  result.add(" > $out/bin/git-revise")

package gitReviseSource:
  versions:
    "0.8.0":
      sourceRevision = "v" & GitReviseVersion
      sourceUrl = GitReviseSourceUrl
      sourceRepository = GitReviseSourceRepository

  fetch:
    url: GitReviseSourceUrl
    sha256: GitReviseSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs the installed command once, to check the copied package imports
    ## and reports the pinned version.
    "python3 >=3.8"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `git-revise`:
    build:
      shell "rm -rf $out/bin $out/" & GitReviseModuleRoot & " && " &
        "mkdir -p $out/bin $out/" & GitReviseModuleRoot
      shell "cp -a $extracted/gitrevise $out/" & GitReviseModuleRoot & "/"
      shell launcherCommand()
      shell "chmod +x $out/bin/git-revise"
      shell "test \"$(PYTHONDONTWRITEBYTECODE=1 python3 $out/bin/git-revise --version)\" = " &
        GitReviseVersion & " || " &
        "{ echo 'git-revise does not report " & GitReviseVersion & "' >&2; exit 1; }"

  runtimeDeps:
    ## The launcher's interpreter.
    "python3 >=3.8"
    ## git-revise drives the repository through the `git` command on PATH.
    "git"

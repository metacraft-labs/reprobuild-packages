## itstool built from its upstream 2.0.7 release.
##
## itstool extracts translatable text from XML (DocBook, Mallard, ITS
## rules) into PO files and merges translations back. GNOME projects run
## it at build time for their user help: gdm's `src/docs` subdirectory,
## for example, calls `find_program('itstool')` unconditionally.
##
## itstool is one Python script plus the ITS rule files. `configure` finds
## the Python interpreter (`AM_PATH_PYTHON`) and checks that it can
## `import libxml2`; `make install` writes `bin/itstool` with that
## interpreter in its `#!` line, `share/itstool/its/*.its` and
## `share/man/man1/itstool.1`. The script imports libxml2's Python binding
## at start-up, so the binding is needed both to configure and to run. The
## recipe takes it from the catalog's `python-libxml2`:
##
##   * configure: the binding's `lib/python3.*/site-packages` directory
##     (found by a glob, so any Python 3 minor version works) and its
##     `lib` go on `PYTHONPATH` and `LD_LIBRARY_PATH`;
##   * run time: the installed script moves to `bin/.itstool-wrapped`,
##     and `bin/itstool` becomes a shell wrapper that sets the same two
##     paths before running it, as nixpkgs' `wrapPythonPrograms` does. A
##     consumer such as gdm's Meson build needs nothing beyond the
##     wrapper on `PATH`.
##
## The builtin ITS rules are found relative to the script, not under the
## configure prefix: `DATADIR` becomes `<script dir>/../share`, so the
## rules installed beside the script are used wherever the install tree
## is mirrored, never a host's `/usr/share/itstool`. itstool ignores
## `DATADIR` when `XDG_DATA_DIRS` is set, so the wrapper then puts the
## same `share` directory in front of it.
##
## Source: the release tarball on files.itstool.org. Its SHA-256 is the
## one upstream publishes beside it (`itstool-2.0.7.tar.bz2.sha256sum`);
## the downloaded bytes matched it, and nixpkgs and Spack record the same
## digest.
##
## Prior art: nixpkgs `pkgs/by-name/it/itstool/package.nix` applies
## upstream commit 19f9580 (pull request 51: raw-string regular
## expressions, which Python 3.12 and later otherwise warn about on every
## run), takes `python3.pkgs.libxml2` and wraps the script with it.
## Spack's `itstool/package.py` depends on `libxml2+python` for build and
## run. This recipe applies the same upstream change, as a `sed` that
## reproduces commit 32c7d07 exactly, and keeps upstream's configure check
## (nixpkgs removes it only to cross-compile).
##
## Status: not built.

import std/os

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  ItstoolVersion* = "2.0.7"
  ItstoolSourceUrl* =
    "https://files.itstool.org/itstool/itstool-" & ItstoolVersion & ".tar.bz2"
  ItstoolSourceHash* =
    "6b9a7cd29a12bb95598f5750e8763cee78836a1a207f85b74d8b3275b27e87ca"
  ItstoolSourceRepository* = "https://github.com/itstool/itstool"
  ## Upstream commit 32c7d07 ("Fix insufficiently quoted regular
  ## expressions", merged as 19f9580 after 2.0.7). Running it twice
  ## changes nothing.
  ItstoolRawRegexPatch* = """sed -i -e "s/re\.sub('\\\\s+'/re.sub(r'\\\\s+'/g" -e "s/re\.compile('(\.\*) /re.compile(r'(.*) /" -e "s/_locale_pattern = re\.compile('/_locale_pattern = re.compile(r'/" src/itstool.in"""
  ## `DATADIR` relative to the installed script instead of the configure
  ## prefix. Running it twice changes nothing.
  ItstoolRelativeDatadirPatch* = """sed -i 's|^DATADIR="@DATADIR@"$|DATADIR=__import__("os").path.join(__import__("os").path.dirname(__import__("os").path.realpath(__file__)), "..", "share")|' src/itstool.in"""
  ## The name the installed script is moved to behind the wrapper.
  ItstoolWrappedName* = ".itstool-wrapped"
  ItstoolNativeBuildDeps* = [
    "make",
    "python3 >=3.9",
    "python-libxml2",
    # The source patches.
    "sed",
    # The wrapper step after `make install`.
    "mv",
    "chmod",
  ]
  ItstoolRuntimeDeps* = [
    "python3 >=3.9",
    "python-libxml2",
    # `bin/itstool` is a shell wrapper.
    "sh",
  ]

proc itstoolPythonPathExport*(bindingRoot: string): string =
  ## Shell that puts the binding's site-packages directory on
  ## `PYTHONPATH`, whatever Python 3 minor version it was built for.
  "for d in " & quoteShell(bindingRoot) &
    "/usr/lib/python3.*/site-packages; do " &
    "if [ -d \"$d\" ]; then PYTHONPATH=\"$d${PYTHONPATH:+:$PYTHONPATH}\"; fi; " &
    "done; export PYTHONPATH"

proc itstoolWrapperScript*(bindingRoot: string): string =
  ## `bin/itstool`: set the binding's paths, and the ITS rule directory
  ## when `XDG_DATA_DIRS` would otherwise hide it, then run the script.
  "#!/bin/sh\n" &
    "here=\"${0%/*}\"\n" &
    itstoolPythonPathExport(bindingRoot) & "\n" &
    "LD_LIBRARY_PATH=" & quoteShell(bindingRoot & "/usr/lib") &
    "${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\n" &
    "export LD_LIBRARY_PATH\n" &
    "if [ -n \"${XDG_DATA_DIRS:-}\" ]; then " &
    "XDG_DATA_DIRS=\"$here/../share:$XDG_DATA_DIRS\"; export XDG_DATA_DIRS; fi\n" &
    "exec \"$here/" & ItstoolWrappedName & "\" \"$@\"\n"

proc itstoolWrapCommand*(bindingRoot: string): string =
  ## Run after `make install`, with `REPRO_AUTOTOOLS_INSTALL_ROOT` set to
  ## the staged install tree.
  "cd \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin\" && " &
    "mv itstool " & ItstoolWrappedName & " && " &
    "printf '%s' " & quoteShell(itstoolWrapperScript(bindingRoot)) &
    " > itstool && chmod 0755 itstool " & ItstoolWrappedName

proc itstoolBindingRoot*(): string =
  ## The install mirror of the catalog's `python-libxml2`.
  sourcePackageInstallRoot("python-libxml2")

proc itstoolBuildEnvironment*(bindingRoot: string): seq[(string, string)] =
  ## Where configure's `import libxml2` check finds the binding's
  ## libraries. `PYTHONPATH` is set by `itstoolPythonPathExport`.
  @[
    ("LD_LIBRARY_PATH", bindingRoot / "usr" / "lib"),
    ("PYTHONNOUSERSITE", "1"),
  ]

package itstoolSource:
  versions:
    "2.0.7":
      sourceRevision = ItstoolVersion
      sourceUrl = ItstoolSourceUrl
      sourceRepository = ItstoolSourceRepository

  fetch:
    url: ItstoolSourceUrl
    sha256: ItstoolSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## configure records this interpreter in the script's `#!` line.
    "python3 >=3.9"
    ## configure refuses to continue when Python cannot import libxml2.
    "python-libxml2"
    ## The source patches.
    "sed"
    ## The wrapper step after `make install`.
    "mv"
    "chmod"

  config:
    discard

  executable itstool:
    ## `bin/itstool` (the wrapper) and `bin/.itstool-wrapped`, with the
    ## ITS rules under `share/itstool/its`.
    discard

  build:
    setCurrentOwningPackageOverride("itstoolSource")
    try:
      let bindingRoot = itstoolBindingRoot()
      let pkg = autotools_package(
        srcDir = "./src",
        # The patches run in configure's shell, so the export reaches
        # configure's `import libxml2` check.
        srcPatches = @[
          ItstoolRawRegexPatch,
          ItstoolRelativeDatadirPatch,
          itstoolPythonPathExport(bindingRoot),
        ],
        postInstallCommands = @[itstoolWrapCommand(bindingRoot)],
        extraEnv = itstoolBuildEnvironment(bindingRoot))
      discard pkg.executable("itstool")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "python3 >=3.9"
    "python-libxml2"
    "sh"

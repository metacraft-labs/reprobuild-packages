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
## at start-up, so the binding is needed both to configure and to run:
## the recipe takes it from the catalog's `python-libxml2` and puts that
## package's site-packages directory and libraries on `PYTHONPATH` and
## `LD_LIBRARY_PATH` while it builds. A consumer that runs itstool needs
## the same two paths.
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
  ## The interpreter series of the catalog's `python3`, which names the
  ## binding's site-packages directory.
  ItstoolPythonSeries* = "3.13"
  ## Upstream commit 32c7d07 ("Fix insufficiently quoted regular
  ## expressions", merged as 19f9580 after 2.0.7). Running it twice
  ## changes nothing.
  ItstoolRawRegexPatch* = """sed -i -e "s/re\.sub('\\\\s+'/re.sub(r'\\\\s+'/g" -e "s/re\.compile('(\.\*) /re.compile(r'(.*) /" -e "s/_locale_pattern = re\.compile('/_locale_pattern = re.compile(r'/" src/itstool.in"""
  ItstoolNativeBuildDeps* = [
    "make",
    "python3 >=3.9",
    "python-libxml2",
  ]
  ItstoolRuntimeDeps* = [
    "python3 >=3.9",
    "python-libxml2",
  ]

proc itstoolBuildEnvironment*(): seq[(string, string)] =
  ## Where configure's `import libxml2` check finds the binding.
  @[
    ("PYTHONPATH", sourcePackageInstallPath("python-libxml2", "usr", "lib",
      "python" & ItstoolPythonSeries, "site-packages")),
    ("LD_LIBRARY_PATH", sourcePackageInstallPath("python-libxml2", "usr",
      "lib")),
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

  config:
    discard

  executable itstool:
    ## `bin/itstool`, with the ITS rules under `share/itstool/its`.
    discard

  build:
    setCurrentOwningPackageOverride("itstoolSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        srcPatches = @[ItstoolRawRegexPatch],
        extraEnv = itstoolBuildEnvironment())
      discard pkg.executable("itstool")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "python3 >=3.9"
    "python-libxml2"

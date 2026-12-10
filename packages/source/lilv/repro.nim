## Lilv, the LV2 plugin host library, from the upstream release.
##
## Lilv discovers installed LV2 plugins, reads their Turtle descriptions and
## instantiates them. PipeWire's filter-chain, Audacity, EasyEffects, Ardour
## and most other LV2 hosts load plugins through it. Its command-line tools
## list (`lv2ls`), describe (`lv2info`), run (`lv2apply`) and benchmark
## (`lv2bench`) plugins.
##
## Source: the release tarball on download.drobilla.net. Upstream publishes
## only a detached OpenPGP signature beside it, no checksum file, so the
## SHA-256 below was computed over the bytes downloaded from that URL. It
## equals the hash nixpkgs pins for the same release.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, with Meson from its release-tarball realization.
##
## The version matrix is lilv's own `meson.build` minimum: zix 0.6.0,
## serd 0.30.10, sord 0.16.20, lv2 1.18.2 and sratom 0.6.10. The catalog's
## recipes for those packages are newer.
##
## Options follow nixpkgs (`pkgs/by-name/li/lilv`): docs off, tools built
## with libsndfile (for `lv2apply`), the Python module built because
## python3 is a build input, and the default plugin search path set
## explicitly. Spack has no lilv package. The recipe exposes those three
## choices as configurables, with nixpkgs' defaults:
##
## - `tools` (default on): the four command-line tools and their man pages.
##   Off, Meson builds no tool and the recipe harvests none. libsndfile is
##   used only by the tools, but it stays a declared dependency either way:
##   the catalog has no way yet to make a dependency follow a configurable.
## - `pythonBindings` (default on): `lilv.py`, a ctypes module that loads
##   `liblilv-0.so` at run time, installed into python3's site-packages.
##   python3 stays a declared run-time dependency when it is off, for the
##   same reason.
## - `defaultLv2Path`: the search path compiled in for when `LV2_PATH` is
##   unset. nixpkgs adds its profile directories; this catalog installs
##   plugins under the `/usr` prefix, so the default is the user's `~/.lv2`
##   then `/usr/local/lib/lv2` and `/usr/lib/lv2`. Setting it here keeps the
##   path independent of Meson's `libdir`.
##
## Tests stay off: nixpkgs builds them but does not run them.
##
## `meson install` byte-compiles `lilv.py`, as nixpkgs leaves it doing: a
## read-only store cannot get `.pyc` files written at run time.
## `SOURCE_DATE_EPOCH` makes Python write hash-based `.pyc` files instead
## of ones keyed by the source file's mtime, so the bytecode is
## reproducible, as for the catalog's other Meson-built Python modules.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LilvVersion* = "0.28.0"
  LilvSourceUrl* =
    "https://download.drobilla.net/lilv-" & LilvVersion & ".tar.xz"
  LilvSourceHash* =
    "8dcb70adb5cf072335115a6b091f4113710bdc73abaadaa3f9e9c1e55957b149"
  LilvSourceRepository* = "https://gitlab.com/lv2/lilv"
  LilvConfigureOptions* = [
    "docs=disabled",
    "tests=disabled",
  ]
  LilvBuildEnv* = [
    ("PYTHONNOUSERSITE", "1"),
    ("SOURCE_DATE_EPOCH", "315532800"),
  ]
  LilvDefaultLv2Path* = "~/.lv2:/usr/local/lib/lv2:/usr/lib/lv2"
  LilvToolsConfigKey* = "package.lilvSource.tools"
  LilvPythonBindingsConfigKey* = "package.lilvSource.pythonBindings"
  LilvDefaultLv2PathConfigKey* = "package.lilvSource.defaultLv2Path"
  LilvNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "python3",
  ]
  LilvBuildDeps* = [
    "zix >=0.6.0",
    "serd >=0.30.10",
    "sord >=0.16.20",
    "lv2 >=1.18.2",
    "sratom >=0.6.10",
    "libsndfile >=1.0.0",
  ]
  LilvRuntimeDeps* = [
    "zix >=0.6.0",
    "serd >=0.30.10",
    "sord >=0.16.20",
    "lv2 >=1.18.2",
    "sratom >=0.6.10",
    "libsndfile >=1.0.0",
    "python3",
  ]

func lilvFeature(on: bool): string =
  if on: "enabled" else: "disabled"

func lilvMesonOptions*(tools, pythonBindings: bool;
                       defaultLv2Path: string): seq[string] =
  ## The Meson options for one choice of the configurables. Rendered rather
  ## than written out so the build and the tests cannot disagree.
  result = @LilvConfigureOptions
  result.add("tools=" & lilvFeature(tools))
  result.add("bindings_py=" & lilvFeature(pythonBindings))
  result.add("default_lv2_path=" & defaultLv2Path)

func lilvToolArtifacts*(tools: bool): seq[string] =
  ## The tool artifacts the build harvests: none when the tools are off,
  ## because Meson then installs none.
  if tools: @["lv2ls", "lv2info", "lv2apply", "lv2bench"] else: @[]

proc lilvRequestedToolArtifacts*(): seq[string] =
  ## The tool artifacts for the configurables as currently set.
  lilvToolArtifacts(readConfigurable[bool](LilvToolsConfigKey))

proc lilvRequestedMesonOptions*(): seq[string] =
  ## The Meson options for the configurables as currently set.
  lilvMesonOptions(
    readConfigurable[bool](LilvToolsConfigKey),
    readConfigurable[bool](LilvPythonBindingsConfigKey),
    readConfigurable[string](LilvDefaultLv2PathConfigKey))

package lilvSource:
  versions:
    "0.28.0":
      sourceRevision = "v" & LilvVersion
      sourceUrl = LilvSourceUrl
      sourceRepository = LilvSourceRepository

  fetch:
    url: LilvSourceUrl
    sha256: LilvSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    "gcc >=11"
    ## zix-0, serd-0, sord-0, lv2, sratom-0 and sndfile are found through
    ## pkg-config.
    "pkg-config"
    ## Meson's python module locates the interpreter whose site-packages
    ## receive `lilv.py`.
    "python3"

  buildDeps:
    "zix >=0.6.0"
    "serd >=0.30.10"
    "sord >=0.16.20"
    "lv2 >=1.18.2"
    "sratom >=0.6.10"
    ## `lv2apply` and `lv2bench` read and write audio files with it.
    "libsndfile >=1.0.0"

  config:
    ## Build `lv2ls`, `lv2info`, `lv2apply` and `lv2bench`.
    tools: bool = true
    ## Install the `lilv.py` ctypes module for python3.
    pythonBindings: bool = true
    ## The plugin search path used when `LV2_PATH` is unset.
    defaultLv2Path: string = "~/.lv2:/usr/local/lib/lv2:/usr/lib/lv2"

  library libLilv:
    ## `liblilv-0.so.0`, `include/lilv-0/lilv/lilv.h` (and the C++ wrapper
    ## `lilvmm.hpp`) and `lilv-0.pc`.
    discard

  executable lv2ls:
    ## Lists the URIs of installed plugins.
    discard

  executable lv2info:
    ## Prints the ports, presets and properties of a plugin.
    discard

  executable lv2apply:
    ## Runs a plugin over an audio file.
    discard

  executable lv2bench:
    ## Measures the run time of every installed plugin.
    discard

  build:
    setCurrentOwningPackageOverride("lilvSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = lilvRequestedMesonOptions(),
        wrapMode = "nofallback",
        extraEnv = @LilvBuildEnv)
      discard pkg.library("libLilv")
      for tool in lilvRequestedToolArtifacts():
        discard pkg.executable(tool)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zix >=0.6.0"
    "serd >=0.30.10"
    "sord >=0.16.20"
    "lv2 >=1.18.2"
    "sratom >=0.6.10"
    "libsndfile >=1.0.0"
    ## `lilv.py` runs on it.
    "python3"

## sysbench built from its upstream 1.0.20 release.
##
## sysbench is a scriptable, multi-threaded benchmark driven by LuaJIT. Its
## built-in tests load the CPU, memory, threads, mutexes and file I/O, and
## the bundled Lua scripts run OLTP workloads against a database server when
## a database driver is compiled in.
##
## Upstream tags releases on GitHub and publishes no tarball or checksum of
## its own. GitHub's archive host did not answer from the sandbox this recipe
## was written in, so the fetch pins the Fedora lookaside cache's copy of the
## `1.0.20` tag archive, which that cache keeps at a path named by its
## SHA-512. The SHA-256 below was computed from bytes downloaded here and
## matches the SHA-256 Spack records for the same tag archive.
##
## Status: built in the cloud sandbox (V2).
##
## The tag archive ships `configure.ac` and `Makefile.am` but no generated
## `configure`, so the constructor runs `autoreconf -fi` first; `pkg.m4`
## must be on aclocal's path and `pkg-config` on PATH even though nothing
## here is found through it. LuaJIT 2.1.0-beta2 and Concurrency Kit are
## bundled under `third_party/` and built during `make`, as in Spack.
## Neither bundled build supports building outside the source tree, so the
## build runs in the source tree, as procps does.
##
## Configure flags: `--without-gcc-arch` keeps the build machine's
## `-march` out of the binary (Fedora, Debian and Alpine pass it as well);
## `--without-lib-prefix` stops configure from adding `/usr/include` and
## `/usr/lib` search paths of the configured prefix; `--enable-aio` builds
## the Linux AIO file test mode against libaio, as Nixpkgs does on Linux,
## and a check after configure fails the build if libaio was not found;
## `ac_cv_prog_XSLTPROC=` skips the DocBook manual, which would otherwise
## depend on whether the build machine has xsltproc and DocBook stylesheets
## (the installed `manual.html` is then empty).
##
## Deviations from prior art: Nixpkgs (`pkgs/by-name/sy/sysbench`) links the
## system LuaJIT and libmysqlclient, and Spack (`sysbench`) has a `mysql`
## variant that is on by default. The catalog has neither LuaJIT nor a MySQL
## client library, so the bundled LuaJIT is used and the build passes
## `--without-mysql`; none of the built-in tests needs a database. That
## leaves no Spack variant or Nixpkgs argument to mirror as an option.
## Nixpkgs replaces two probes in the bundled Concurrency Kit's configure for
## cross builds; a native build does not need them.
##
## Reproducibility: LuaJIT is built with the build directory as its PREFIX,
## which would compile that absolute path into the binary through
## `-DLUA_ROOT`; the recipe deletes that define from LuaJIT's Makefile, so
## LuaJIT keeps its built-in `/usr/local` defaults (sysbench sets its own
## Lua search paths). Configure and the Concurrency Kit's configure both
## stamp `git rev-parse` output into the build when they run inside any git
## work tree, so `GIT_DIR` points at `/dev/null` and the version stays
## "1.0.20". `SOURCE_DATE_EPOCH` is pinned to the 1.0.20 release commit's
## time, which is also the mtime of every file in the archive.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SysbenchVersion* = "1.0.20"
  SysbenchSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/sysbench/sysbench-1.0.20.tar.gz/" &
      "sha512/510453f26c4304eee74cff82a99356b668478f97eaf942fa3654a27692743b5" &
      "2d39dda526fa8d136568b5ad136157c8658ae5eb2ae4e8593b161dcd49621f24f/" &
      "sysbench-1.0.20.tar.gz"
  SysbenchSourceHash* =
    "e8ee79b1f399b2d167e6a90de52ccc90e52408f7ade1b9b7135727efe181347f"
  SysbenchSourceRepository* = "https://github.com/akopytov/sysbench"
  SysbenchSourceDateEpoch* = "1587743507"
    ## 2020-04-24T15:51:47Z, the commit time of the 1.0.20 release.
  SysbenchConfigureOptions* = [
    "--without-mysql",
    "--without-gcc-arch",
    "--without-lib-prefix",
    "--enable-aio",
    "ac_cv_prog_XSLTPROC=",
  ]
  SysbenchLuajitMakefile* =
    "./src/third_party/luajit/luajit/src/Makefile"
  SysbenchSourcePatches* = [
    "sed -i '/-DLUA_ROOT=/d' " & SysbenchLuajitMakefile,
    "test \"$(grep -c -- -DLUA_ROOT= " & SysbenchLuajitMakefile & ")\" = 0",
  ]
  SysbenchPostConfigureCommands* = [
    "grep -qx '#define HAVE_LIBAIO 1' config/config.h",
  ]
  SysbenchEnv* = [
    ("SOURCE_DATE_EPOCH", SysbenchSourceDateEpoch),
    ("GIT_DIR", "/dev/null"),
  ]
  SysbenchNativeBuildDeps* = [
    "awk",
    "diff",
    "autoconf",
    "automake",
    "libtool",
    "m4",
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
    "grep",
    "tar",
  ]
  SysbenchBuildDeps* = [
    "libaio",
  ]

package sysbenchSource:
  versions:
    "1.0.20":
      sourceRevision = SysbenchVersion
      sourceUrl = SysbenchSourceUrl
      sourceRepository = SysbenchSourceRepository

  fetch:
    url: SysbenchSourceUrl
    sha256: SysbenchSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Used by configure, config.status and the bundled Concurrency Kit's
    ## configure.
    "awk"
    "diff"
    ## `autoreconf -fi` generates configure from the tag archive.
    "autoconf"
    "automake"
    "libtool"
    "m4"
    "make"
    "gcc >=11"
    ## configure refuses to run without a pkg-config binary.
    "pkg-config"
    ## The Lua scripts compiled into the binary are converted to C with sed,
    ## the Concurrency Kit's configure greps /proc/cpuinfo, and both bundled
    ## projects are copied into scratch directories with tar.
    "sed"
    "grep"
    "tar"

  buildDeps:
    ## The `--file-io-mode=async` file test.
    "libaio"

  config:
    discard

  executable sysbench:
    ## `/usr/bin/sysbench`, with the OLTP Lua scripts under `share/sysbench`
    ## and upstream's test suite under `share/sysbench/tests`.
    discard

  build:
    setCurrentOwningPackageOverride("sysbenchSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = @SysbenchConfigureOptions,
        patchHardcodedFile = true,
        srcPatches = @SysbenchSourcePatches,
        postConfigureCommands = @SysbenchPostConfigureCommands,
        extraEnv = @SysbenchEnv)
      discard pkg.executable("sysbench")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libaio"

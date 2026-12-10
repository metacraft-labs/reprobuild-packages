## traceroute, built from the upstream release tarball.
##
## The Linux traceroute (traceroute.sourceforge.net) prints the route packets
## take to a network host. It probes with UDP by default and with ICMP, TCP,
## UDP-Lite, DCCP or raw IP packets on request, for IPv4 and IPv6.
##
## Source: the 2.1.6 release tarball on SourceForge (2024-09-13), the latest
## release. The author publishes no checksum or signature; SourceForge
## publishes the file's SHA-256 in its file listing. The SHA-256 below equals
## that published value, the bytes downloaded from the URL, the hash nixpkgs
## pins, and the `Checksums-Sha256` of Debian's `traceroute_2.1.6-1.dsc`.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64.
##
## The project ships plain makefiles and no configure step. `make` builds
## the support library and the program; a second `make install` copies
## `bin/traceroute` and `traceroute.8` under `$(DESTDIR)$(prefix)`, and
## nothing else, as in nixpkgs. The `traceroute6` link and the wrapper
## scripts that Debian and Fedora add by hand are not installed:
## `traceroute -6`, `-T` and `-I` select the same modes.
##
## nixpkgs (`pkgs/by-name/tr/traceroute`) passes `prefix`, `LDFLAGS=-lm` and
## `env=yes`, and deletes `-lm` from `LIBS`. Spack has no traceroute
## package. Upstream has no build options and nixpkgs offers no override
## arguments, so there is no configuration to offer.
##
## Two changes to upstream's makefiles, both for a hermetic build:
##
## - `-lm` stays on the link line but is no longer a make prerequisite.
##   Upstream lists it in `LIBS`, which also feeds the program's
##   prerequisites, and GNU make then looks for `libm` only in `/lib`,
##   `/usr/lib` and its own prefix: with any other toolchain the build stops
##   at "No rule to make target '-lm'". nixpkgs' fix also drops upstream's
##   `-s` and puts `-lm` before the objects; this one keeps upstream's link
##   line.
## - `out`, where the install is staged inside the build tree, joins
##   `SKIPDIRS`, because the top makefile takes every subdirectory for a
##   subproject.
##
## At run time the default UDP probes and `-U` need no privilege. `-I`
## (ICMP) needs a raw socket or a group inside `net.ipv4.ping_group_range`;
## `-T`, `-D`, `-P` and the `tcpconn` module need `cap_net_raw`. The recipe
## grants no capability.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TracerouteVersion* = "2.1.6"
  TracerouteSourceUrl* =
    "https://downloads.sourceforge.net/project/traceroute/traceroute/" &
      "traceroute-" & TracerouteVersion & "/traceroute-" & TracerouteVersion &
      ".tar.gz"
  TracerouteSourceHash* =
    "9ccef9cdb9d7a98ff7fbf93f79ebd0e48881664b525c4b232a0fcec7dcb9db5e"
  TracerouteSourceRepository* = "https://sourceforge.net/projects/traceroute"
  ## GNU make command-line assignments for both the build and the install.
  TracerouteMakeVars* = [
    "prefix=/usr",
    "SKIPDIRS=tmp% out",
  ]
  ## Keeps `-lm` out of the program's make prerequisites, then fails the
  ## build if the line did not change. The expression matches one line of
  ## the 2.1.6 `Make.rules`.
  TracerouteSourcePatches* = [
    "sed -i 's|^LIBDEPS = $(filter-out -L%,$(LIBS))$|" &
      "LIBDEPS = $(filter-out -L% -lm,$(LIBS))|' src/Make.rules",
    "if ! grep -q '^LIBDEPS = $(filter-out -L% -lm,$(LIBS))$' " &
      "src/Make.rules; then " &
      "echo 'traceroute: Make.rules still makes -lm a prerequisite' >&2; " &
      "exit 1; fi",
  ]
  TracerouteNativeBuildDeps* = [
    "gcc >=11",
    "make",
    "binutils",
    "sed",
    "grep",
    "cp",
    "mkdir",
    "rm",
  ]

package tracerouteSource:
  versions:
    "2.1.6":
      sourceRevision = TracerouteVersion
      sourceUrl = TracerouteSourceUrl
      sourceRepository = TracerouteSourceRepository

  fetch:
    url: TracerouteSourceUrl
    sha256: TracerouteSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make"
    ## `ar` and `ranlib` archive the support library.
    "binutils"
    ## The makefile patch and its check.
    "sed"
    "grep"
    ## The source copy into the build tree, and `make install`, which
    ## copies with `cp` into directories it makes with `mkdir -p`.
    "cp"
    "mkdir"
    "rm"

  buildDeps:
    ## libc and libm only.
    discard

  config:
    discard

  executable traceroute:
    ## Prints the route to a network host.
    discard

  build:
    setCurrentOwningPackageOverride("tracerouteSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @TracerouteMakeVars,
        skipConfigure = true,
        srcPatches = @TracerouteSourcePatches)
      discard pkg.executable("traceroute")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

# The Makefile's bison and flex checks run `which`, which no tool identity
# provides; `command -v` is the shell's own lookup and answers the same
# question. The count check stops the build if the Makefile no longer has
# exactly those two checks.
const LmSensorsSrcPatches* = @[
  "sed -i 's/if ! which \\$(BISON)/if ! command -v $(BISON)/; " &
    "s/if ! which \\$(FLEX)/if ! command -v $(FLEX)/' src/Makefile",
  "test \"$(grep -c 'if ! command -v \\$(BISON)\\|if ! command -v \\$(FLEX)' src/Makefile)\" = 2",
]

package lmSensorsSource:
  versions:
    "3.6.0":
      sourceRevision = "V3-6-0"
      sourceUrl = "https://github.com/lm-sensors/lm-sensors/archive/refs/tags/V3-6-0.tar.gz"
      sourceRepository = "https://github.com/lm-sensors/lm-sensors"
  fetch:
    url: "https://github.com/lm-sensors/lm-sensors/archive/refs/tags/V3-6-0.tar.gz"
    sha256: "0591f9fa0339f0d15e75326d0365871c2d4e2ed8aa1ff759b3a55d3734b7d197"
    extractStrip: 1
  nativeBuildDeps:
    # A build step's PATH holds only the tools declared here. make, gcc,
    # bison and flex plus the entries below are the programs the copy,
    # make, make install and cleanup steps run, recorded by running every
    # step with each tool behind a logging wrapper; bison runs m4 by name.
    # The install step also runs install, a coreutils program with no tool
    # identity of its own, found in the coreutils directory the entries
    # below put on PATH. The Makefile checks for bison and flex with
    # `which`, which has no tool identity either, so the srcPatches below
    # change those checks to the shell's `command -v`; with `which` absent
    # the checks fail and the build stops; grep counts the patched checks.
    # awk and diff are not run by this build: they are the tools the
    # autotools constructor's configure step names, declared here so those
    # names resolve, as in the other autotools recipes.
    #
    # sensors' Module.mk runs `/sbin/ldconfig -p | grep` (ldconfig by
    # absolute path) and links -liconv when the host's ld cache lists a
    # libiconv.so. The make command line sets LIBICONV to empty, so the
    # link does not depend on the build host (glibc provides iconv). make
    # still runs that probe while reading Module.mk and discards its
    # result; it prints an error where /sbin/ldconfig is absent.
    "awk"
    "diff"
    "make"
    "gcc >=11"
    "bison"
    "flex"
    "m4"
    "sh"
    "ar"
    "sed"
    "grep"
    "cp"
    "dirname"
    "find"
    "ln"
    "mkdir"
    "rm"
  config:
    discard
  library libsensors:
    discard
  executable sensors:
    discard
  build:
    setCurrentOwningPackageOverride("lmSensorsSource")
    try:
      let pkg = autotools_package(srcDir = "./src", configureOptions = @[
        "PREFIX=/usr",
        "BINDIR=/usr/bin",
        "SBINDIR=/usr/bin",
        "LIBDIR=/usr/lib",
        "INCLUDEDIR=/usr/include",
        "MANDIR=/usr/share/man",
        "ETCDIR=/etc",
        "LIBICONV=",
      ], skipConfigure = true, srcPatches = LmSensorsSrcPatches)
      discard pkg.library("libsensors")
      discard pkg.executable("sensors")
    finally:
      clearCurrentOwningPackageOverride()
  runtimeDeps:
    # sensors-detect and sensors-conf-convert are perl scripts and
    # fancontrol and pwmconfig are bash scripts. Their shebangs are the
    # absolute upstream paths (#!/usr/bin/perl -w, #!/bin/bash) and are
    # installed unchanged.
    "perl"
    "bash"

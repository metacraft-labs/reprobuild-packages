## perf built from `tools/perf` of the Linux kernel source.
##
## perf is the Linux profiler: hardware and software counters, sampling,
## tracepoints and kprobes, `perf record`/`report`/`top`/`stat`/`trace`.
##
## Source: the same Linux 6.6.142 tarball the catalog's kernel recipe
## (`packages/source/kernel`) pins, so perf matches the kernel ReproOS
## boots. The SHA-256 is the one kernel.org publishes in
## `pub/linux/kernel/v6.x/sha256sums.asc`; the tarball downloaded for this
## recipe matches it. A kernel bump bumps both recipes.
##
## Verification: built in the cloud sandbox (V2): a path-mode `repro build`
## against the catalog's elfutils, libtraceevent, libbpf, zlib, xz, zstd,
## libcap, openssl and linux-headers built from source. `perf --version`
## reports 6.6.142, and `perf version --build-options` shows dwarf, libelf,
## libtraceevent, bpf, zlib, lzma, zstd and libcrypto on. Digest and
## archive contents checked, recipe contract tests pass.
##
## Build: upstream's `tools/perf/Makefile` driven from the top of the
## kernel tree through a `GNUmakefile` (which GNU make reads before the
## kernel's own `Makefile`) whose `all` and `install` targets forward to
## `tools/perf`; every other target goes to the kernel `Makefile`, so
## `PERF-VERSION-GEN`'s `make -C ../.. kernelversion` still stamps the
## version. The make command-line assignments reach the sub-make through
## MAKEFLAGS. perf's Makefile probes for every optional library and links
## whatever it finds, so each library this recipe does not declare is
## switched off explicitly (`NO_*`), and each one
## it declares is a configurable below. `WERROR=0` as in Nixpkgs. Python is
## needed at build time for the PMU event tables (jevents); `PYTHON` and
## `PYTHON_CONFIG` are named explicitly because perf's Makefile otherwise
## falls back to a bare `python`. `install-tools` installs `bin/perf`, its
## `trace` link, `libexec/perf-core`, `share/perf-core` and the bash
## completion, without the self-test tree or the man pages (which need
## asciidoc and xmlto, not in this catalog).
##
## Prior art mirrored:
##   * Nixpkgs `pkgs/by-name/pe/perf/package.nix`: `WERROR=0`,
##     `install-tools`, and its `withZstd` and `withLibcap` arguments (both
##     default on) as the `zstd` and `libcap` configurables; libcrypto on.
##   * Spack `linux_perf/package.py`: the `libtraceevent`, `xz`, `zstd`,
##     `libcap` and `openssl` variants (all default on) as configurables
##     here; `NO_LIBAUDIT=1` (its `libaudit` variant defaults off).
##   * The `systemLibbpf` configurable (default on) links the catalog's
##     libbpf (`LIBBPF_DYNAMIC=1`, which perf 6.6 accepts for libbpf >= 1.0);
##     off builds the copy bundled in `tools/lib/bpf` statically, as Nixpkgs
##     does. `BUILD_BPF_SKEL` is never set: it needs clang.
##
## Deviations: libunwind, slang/newt (the TUI), libpfm4, libperl, libpython,
## babeltrace, libnuma, libdebuginfod and the JVMTI agent are off. Spack
## defaults most of them on and Nixpkgs links them; this catalog carries
## none of libunwind, slang, libpfm4, babeltrace or numactl, the elfutils
## recipe builds without debuginfod, and the perl and python scripting
## engines need embeddable interpreter builds that are not established
## here. DWARF unwinding uses libdw instead of libunwind; the report UI is
## the stdio one.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PerfVersion* = "6.6.142"
  PerfSourceUrl* =
    "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-" & PerfVersion &
      ".tar.xz"
  PerfSourceHash* =
    "b2f6607a75cd27b2e368cf2d25e1637e1e0da9dfed4cda536658879eee6f2b70"
  PerfSourceRepository* =
    "https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git"
  PerfConfigKeyPrefix = "package.perfSource."
  PerfLibtraceeventConfigKey* = PerfConfigKeyPrefix & "libtraceevent"
  PerfSystemLibbpfConfigKey* = PerfConfigKeyPrefix & "systemLibbpf"
  PerfXzConfigKey* = PerfConfigKeyPrefix & "xz"
  PerfZstdConfigKey* = PerfConfigKeyPrefix & "zstd"
  PerfLibcapConfigKey* = PerfConfigKeyPrefix & "libcap"
  PerfLibcryptoConfigKey* = PerfConfigKeyPrefix & "libcrypto"
  PerfJeventsConfigKey* = PerfConfigKeyPrefix & "jevents"
  PerfBaseMakeVars* = [
    "prefix=/usr",
    "WERROR=0",
    "V=1",
    "PYTHON=python3",
    "PYTHON_CONFIG=python3-config",
    # Libraries this catalog does not carry, or engines not built here.
    "NO_LIBUNWIND=1",
    "NO_SLANG=1",
    "NO_LIBPFM4=1",
    "NO_LIBPERL=1",
    "NO_LIBPYTHON=1",
    "NO_LIBBABELTRACE=1",
    "NO_LIBNUMA=1",
    "NO_LIBDEBUGINFOD=1",
    "NO_LIBAUDIT=1",
    "NO_JVMTI=1",
    "NO_SDT=1",
  ]
  PerfForwardingMakefile* =
    "printf '.PHONY: all install\\nall:\\n\\t$(MAKE) -C tools/perf\\n" &
      "install:\\n\\t$(MAKE) -C tools/perf install-tools\\n" &
      "GNUmakefile Makefile: ;\\n" &
      "%%: force\\n\\t@$(MAKE) -f Makefile $@\\nforce: ;\\n' > " &
      "./src/GNUmakefile"
  PerfNativeBuildDeps* = [
    "make >=4.3",
    "gcc >=11",
    "binutils >=2.39",
    "flex >=2.6",
    "bison >=3.0",
    "python3 >=3.8",
    "pkg-config",
    "linux-headers >=4.19",
    "bash",
    "sed",
    "awk",
    "grep",
    "diff",
    "find",
  ]
  PerfBuildDeps* = [
    "elfutils",
    "libtraceevent >=1.8",
    "libbpf >=1.0",
    "zlib >=1.2",
    "xz >=5.4",
    "zstd >=1.5",
    "libcap >=2.60",
    "openssl >=3.0",
  ]

proc perfMakeVars*(libtraceevent, systemLibbpf, xz, zstd, libcap, libcrypto,
                   jevents: bool = true): seq[string] =
  ## The make command-line assignments for the given configurables. perf
  ## tests most knobs with `ifdef`, so a feature that stays on is left
  ## unset rather than set to 0.
  result = @PerfBaseMakeVars
  if not libtraceevent: result.add("NO_LIBTRACEEVENT=1")
  if systemLibbpf: result.add("LIBBPF_DYNAMIC=1")
  if not xz: result.add("NO_LZMA=1")
  if not zstd: result.add("NO_LIBZSTD=1")
  if not libcap: result.add("NO_LIBCAP=1")
  if not libcrypto: result.add("NO_LIBCRYPTO=1")
  if not jevents: result.add("NO_JEVENTS=1")

proc perfMakeVarsRequested*(): seq[string] =
  perfMakeVars(
    libtraceevent = readConfigurable[bool](PerfLibtraceeventConfigKey),
    systemLibbpf = readConfigurable[bool](PerfSystemLibbpfConfigKey),
    xz = readConfigurable[bool](PerfXzConfigKey),
    zstd = readConfigurable[bool](PerfZstdConfigKey),
    libcap = readConfigurable[bool](PerfLibcapConfigKey),
    libcrypto = readConfigurable[bool](PerfLibcryptoConfigKey),
    jevents = readConfigurable[bool](PerfJeventsConfigKey))

package perfSource:
  versions:
    "6.6.142":
      sourceRevision = "v" & PerfVersion
      sourceUrl = PerfSourceUrl
      sourceRepository = PerfSourceRepository

  fetch:
    url: PerfSourceUrl
    sha256: PerfSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make >=4.3"
    "gcc >=11"
    "binutils >=2.39"
    ## The event, PMU and expression grammars are generated at build time.
    "flex >=2.6"
    "bison >=3.0"
    ## jevents.py generates the PMU event and metric tables.
    "python3 >=3.8"
    ## libtraceevent's version is read with `pkg-config --modversion`.
    "pkg-config"
    "linux-headers >=4.19"
    ## check-headers.sh and the installed perf-archive and perf-iostat
    ## scripts run under `/bin/bash`.
    "bash"
    "sed"
    "awk"
    "grep"
    "diff"
    "find"

  buildDeps:
    ## libelf and libdw: symbol resolution, DWARF line info and
    ## libdw-based DWARF unwinding.
    "elfutils"
    ## Tracepoint parsing (`perf trace`, `perf script` on tracepoints).
    "libtraceevent >=1.8"
    "libbpf >=1.0"
    ## Compressed kernel modules and `perf record -z`.
    "zlib >=1.2"
    "xz >=5.4"
    "zstd >=1.5"
    "libcap >=2.60"
    ## SHA-1 build-ids for JIT-generated code.
    "openssl >=3.0"

  config:
    ## Spack `libtraceevent`: tracepoint parsing; off drops `perf trace`.
    libtraceevent: bool = true
    ## Link the catalog's libbpf instead of the bundled static copy.
    systemLibbpf: bool = true
    ## Spack `xz`: LZMA-compressed modules.
    xz: bool = true
    ## Nixpkgs `withZstd`, Spack `zstd`: `perf record -z`.
    zstd: bool = true
    ## Nixpkgs `withLibcap`, Spack `libcap`: capability-aware privilege
    ## checks.
    libcap: bool = true
    ## Spack `openssl`: libcrypto for JIT build-ids.
    libcrypto: bool = true
    ## The vendor PMU event and metric tables (needs python3 at build time).
    jevents: bool = true

  executable perf:
    ## `bin/perf`.
    discard

  build:
    setCurrentOwningPackageOverride("perfSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        makeVars = perfMakeVarsRequested(),
        srcPatches = @[PerfForwardingMakefile])
      discard pkg.executable("perf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "elfutils"
    "libtraceevent >=1.8"
    "libbpf >=1.0"
    "zlib >=1.2"
    "xz >=5.4"
    "zstd >=1.5"
    "libcap >=2.60"
    "openssl >=3.0"

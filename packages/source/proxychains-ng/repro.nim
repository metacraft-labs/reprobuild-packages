## proxychains-ng built from its upstream release tarball.
##
## proxychains-ng forces the TCP connections and DNS lookups of a
## dynamically linked program through SOCKS4, SOCKS5 or HTTP proxies:
## `proxychains4 <program>` preloads `libproxychains4.so` into the program.
## `proxychains4-daemon` is the optional remote-DNS helper.
##
## The archive is the release tarball attached to upstream's GitHub release
## (the same bytes are on the author's own download host). Its SHA-256 was
## computed over bytes downloaded from the release (2026-12-10); upstream
## publishes no checksum file for it. The FreeBSD port and Alpine record the
## same file.
##
## No patches: the two upstream fixes Nixpkgs applies to 4.17, fffd2532 (the
## `freeaddrinfo` prototype) and cc005b71 (CVE-2025-34451, an overflow in
## proxy credential parsing), are both part of 4.18.
##
## The `configure` script is hand-written, not Autoconf: it accepts the
## standard directory options, writes `config.mak` into the directory it
## runs in, and the upstream `Makefile` beside the sources includes that
## file. So the build runs in the source tree (`buildDir = "src"`, as for
## btrfs-progs), with `config.mak` as the configure output. `CC=gcc` names
## the declared compiler; the script otherwise uses `cc`.
##
## `--sysconfdir=/etc` makes `/etc/proxychains.conf` the system-wide
## configuration, after `$PROXYCHAINS_CONF_FILE`, `./proxychains.conf` and
## `~/.proxychains/proxychains.conf`. Nixpkgs keeps the configuration under
## its store prefix and patches the lookup order to try `/etc` first; with
## the system directory as `sysconfdir` that patch is not needed.
##
## Install: upstream's `install` target installs the executables and the
## library; `install-config` and `install-zsh-completion` add the sample
## configuration and the zsh completion, the extra targets Nixpkgs installs.
## The recipe appends a `repro_install` target that runs all three, as the
## bash and bzip2 recipes do for theirs.
##
## Install layout: `proxychains4` finds `libproxychains4.so` by searching
## the directory it was run from (when run by path), then `LIB_DIR`
## (`/usr/lib` here), then `/lib`, `/usr/lib`, `/usr/local/lib` and
## `/lib64`. It never searches the current directory: configure enables
## `SUPER_SECURE` by default (CVE-2015-3887). The staged
## `usr/lib/libproxychains4.so` therefore has to end up at
## `/usr/lib/libproxychains4.so`; run from the staged tree, the launcher
## reports "couldnt locate libproxychains4.so". Preloading the library
## directly works anywhere (`LD_PRELOAD=<path>/libproxychains4.so`).
##
## Prior art: Nixpkgs `pkgs/by-name/pr/proxychains-ng/package.nix` (4.17;
## its one option, `darwinHookMethod`, applies to macOS only). Spack has no
## proxychains-ng package.
##
## Build status: built in the cloud sandbox (V2).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ProxychainsNgVersion* = "4.18"
  ProxychainsNgSourceUrl* =
    "https://github.com/rofl0r/proxychains-ng/releases/download/v" &
      ProxychainsNgVersion & "/proxychains-ng-" & ProxychainsNgVersion &
      ".tar.xz"
  ProxychainsNgSourceSha256* =
    "97e9d08d382643c3703911708762504b0eb41f78cf382b1083754e326386051c"
  ProxychainsNgSourceRepository* = "https://github.com/rofl0r/proxychains-ng"
  ProxychainsNgConfigureOptions* = [
    "--sysconfdir=/etc",
  ]
  ProxychainsNgInstallTargets* = [
    "install",
    "install-config",
    "install-zsh-completion",
  ]
  ## Appends `repro_install`, which runs the three upstream install
  ## targets. Guarded, so a configure that runs again on the same extracted
  ## tree does not append it twice.
  ProxychainsNgInstallTargetPatch* =
    "grep -q '^repro_install:' ./src/Makefile || " &
    "printf '\\n.PHONY: repro_install\\nrepro_install: " &
    "install install-config install-zsh-completion\\n' >> ./src/Makefile"
  ProxychainsNgNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "grep",
    "sed",
    "cut",
    "printf",
    "cat",
    "mkdir",
    "chmod",
    "mv",
    "rm",
  ]

package proxychainsNgSource:
  versions:
    "4.18":
      sourceRevision = "v" & ProxychainsNgVersion
      sourceUrl = ProxychainsNgSourceUrl
      sourceRepository = ProxychainsNgSourceRepository

  fetch:
    url: ProxychainsNgSourceUrl
    sha256: ProxychainsNgSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The hand-written `configure` probes the compiler's predefined macros
    ## with grep, sed and cut and writes `config.mak` with printf; the
    ## `repro_install` target is appended with grep and printf.
    "grep"
    "sed"
    "cut"
    "printf"
    ## `tools/version.sh` reads `VERSION` with cat; `tools/install.sh`
    ## creates the target directories and moves each file into place.
    "cat"
    "mkdir"
    "chmod"
    "mv"
    "rm"

  config:
    discard

  executable proxychains4:
    ## The launcher: `proxychains4 [-q] [-f config] <program> [args]`.
    discard

  executable proxychains4Daemon:
    ## `proxychains4-daemon`, the remote-DNS helper.
    discard

  library libproxychains4:
    ## `libproxychains4.so`, the library the launcher preloads.
    discard

  build:
    setCurrentOwningPackageOverride("proxychainsNgSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = @ProxychainsNgConfigureOptions,
        extraEnv = @[("CC", "gcc")],
        srcPatches = @[ProxychainsNgInstallTargetPatch],
        installTarget = "repro_install",
        configureOutputFiles = @["config.mak"])
      discard pkg.executable("proxychains4")
      discard pkg.executableAlias("proxychains4Daemon",
        sourceName = "proxychains4-daemon")
      # Stages `usr/lib/libproxychains4.so` under its artifact name.
      discard pkg.library("libproxychains4")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard

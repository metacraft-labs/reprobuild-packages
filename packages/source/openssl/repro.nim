## Source-from-tarball openssl recipe — the THIRTIETH real from-source
## production recipe to exercise the M9.H/I/K trio. openssl's unique
## coverage angle vs the prior twenty-nine recipes is the
## ``configureFlags:`` channel feeding ANOTHER custom (non-autotools,
## non-meson, non-cmake) ``./Configure`` script — openssl's
## ``Configure`` (with a capital ``C``) is a Perl script, not a shell
## script, and accepts a quite different flag set than autotools:
## positional target triplet (``linux-x86_64``) FOLLOWED by feature
## toggles in the form ``no-<feature>`` / ``enable-<feature>`` rather
## than the autotools ``--enable-<feature>`` / ``--disable-<feature>``
## convention. The convention layer reuses the abstract
## ``configureFlags:`` channel because (like zlib) the channel carries
## the abstract "argv passed to ``./Configure``" payload regardless of
## the script's internal grammar. This is the SECOND recipe in the
## corpus to drive a custom-configure script through the autotools
## channel (zlib was the first this batch).
##
## ## Why openssl matters for the v1 desktop story
##
## openssl is the TLS + cryptography library underpinning virtually
## every modern Linux desktop network stack: HTTPS in QtNetwork
## (libQt6Network), TLS in glib2's GIO socket layer, TLS in WebKitGTK,
## Plasma's keychain / wallet (kwallet) uses libcrypto for symmetric
## encryption, polkit uses libcrypto for nonce generation, and the
## kernel's IMA / integrity-measurement subsystem hashes binaries with
## libcrypto. Sibling consumers pinning ``libssl >=3.0`` include
## qt6-base (QtNetwork HTTPS / TLS handshake), glib2 (GIO TLS streams
## via the gio-tls module), and the systemd recipe (TLS-handshake
## helpers for systemd-resolved DNS-over-TLS and systemd-networkd
## wireguard glue).
##
## ## Source and sha256
##
## The upstream release tarball, fetched from the GitHub release the
## ``versions:`` block names. Its sha256 was verified on 2026-10-31 two
## ways: it equals the release's published ``.sha256``, and the release's
## detached ``.asc`` signature verifies (GOODSIG/VALIDSIG) by a subkey of the
## OpenSSL signing certificate whose primary fingerprint
## ``B146 647E 45A7 B339 47AB 226B 2A2C 87D1 6169 2D40`` openssl-library.org
## publishes as the trust anchor for release artifacts
## (https://openssl-library.org/source/).
##
## ## Version choice -- 3.5.9 (the 3.5 LTS line)
##
## 3.5 is OpenSSL's current long-term-support line; 3.5.9 is its patch
## release of 2026-09-29. The previous pin, 3.4.0, left support on
## 2026-10-22. The ABI is stable across 3.x, so ``>=3.0`` consumers are
## unaffected by the bump.
##
## sha256 = 603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a
##  (53 279 637 bytes).
##
## ## Build shape
##
## openssl's upstream build uses a hand-rolled Perl ``./Configure``
## script (capital ``C`` — note that there's ALSO a lowercase
## ``./config`` shim that detects the host triplet automatically; we
## skip that and use ``./Configure`` directly with an explicit triplet
## for deterministic builds). The script accepts a quite different flag
## grammar than autotools: positional target triplet first
## (``linux-x86_64``) FOLLOWED by feature toggles of the form
## ``no-<feature>`` / ``enable-<feature>``. The convention layer treats
## the ``configureFlags:`` channel as the abstract "argv passed to
## ``./Configure``" carrier, so a custom-configure recipe reuses the
## same channel without needing a new flag-channel taxonomy. The
## convention layer (M9.K) reads both the M9.H ``fetch:`` block and the
## M9.I ``configureFlags:`` block off this package's registries and
## lowers them into:
##
##   1. a fetch BuildAction whose argv carries the URL + sha256 +
##      extract dest (content-addressed so a re-run hits the cache).
##   2. a ``./Configure`` BuildAction that depends on the fetch action
##      and passes every flag in ``configureFlags:`` to the upstream
##      Configure script, in declared order.
##   3. a ``make`` compile BuildAction (M9.L).
##   4. install/output collection actions for the two library artifacts
##      (M9.L).
##
## M9.K only wires (1) + the flag-injection portion of (2). The
## downstream ``make`` + install glue lands in M9.L; the recipe records
## both library artifacts via the ``library`` blocks so the M9.K
## artifact registry already knows what shared objects to expect.
##
## ## Library artifacts
##
## openssl's build emits two load-bearing shared libraries from a single
## ``./Configure`` + ``make`` invocation:
##
##   * ``libcrypto.so`` — the cryptography primitive library (symmetric
##                         ciphers, asymmetric ciphers, hash functions,
##                         random number generators, ASN.1 encoders).
##                         Consumed independently by kwallet, polkit's
##                         nonce generator, and the kernel's IMA layer.
##   * ``libssl.so``    — the TLS + DTLS protocol implementation
##                         layered on top of libcrypto. Consumed by
##                         QtNetwork, glib2's GIO TLS streams, and
##                         systemd-resolved's DNS-over-TLS layer.
##
## We register the artifacts under the package-level identifiers
## ``libCrypto`` and ``libSsl`` (PascalCased from the upstream SONAMEs
## ``crypto`` and ``ssl``, matching the libExpat / libGlib2 / libZ
## precedent of preserving the canonical ``lib`` prefix while
## PascalCasing the SONAME body).
##
## ## Configurables
##
## v1 ships NO configurables — the Configure flags are hardcoded to the
## modern-desktop baseline per the task brief:
##
##   * ``linux-x86_64`` — explicit target triplet (skips the auto-
##                         detection ``./config`` shim for deterministic
##                         builds).
##   * ``shared``       — build the shared library (libcrypto.so +
##                         libssl.so); openssl's Configure defaults to
##                         shared on Linux but the explicit flag pins
##                         the convention.
##   * ``no-tests``     — skip the upstream test suite (heaviest portion
##                         of the build, not needed at runtime).
##                         Matches the ``--without-tests`` expat
##                         precedent and the ``-Dtests=disabled``
##                         cairo precedent.
##   * ``no-docs``      — skip the manpage / pod2man build (heavy Perl
##                         dependency surface, not needed at runtime).
##                         Matches the ``-Dman=disabled`` systemd
##                         precedent.
##   * ``--release``    — release-mode optimisation; matches the
##                         sibling from-source recipes' release
##                         baseline.
##
## Downstream configuration knobs would live here when the per-distro
## variants need different strategies (e.g. an FIPS variant that adds
## ``enable-fips`` for FedRAMP bundles, or a no-deprecated variant that
## adds ``no-deprecated`` to drop 1.x-era compatibility shims).

import std/[os, strutils]

import repro_project_dsl
import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/adapters/cross_zig
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/operations/zig_c
import repro_dsl_stdlib/types/package_result

# ---------------------------------------------------------------------------
# The target (ReproOS-Add-On-Mode A15)
#
# This recipe builds for whatever the build names: `repro build
# --target=<triple>` fills the active build context's `crossTarget` slot
# (Reprobuild-Standard-Library.md §"CrossTarget"), and `opensslBuildPlan`
# turns the slot into OpenSSL's own vocabulary. A native build is the plan
# the recipe always had. A zig target (`adapters/cross_zig`, the static-musl
# appliance targets) is OpenSSL's target for the family (`linux-armv4` for
# every 32-bit ARM), `no-shared` -- a static-musl consumer links `.a` files
# and the zig musl target has no shared-object runtime to speak of -- with
# zig as `CC`, `AR` and `RANLIB`: OpenSSL's `Configure` takes the toolchain
# from those three, as whole strings `make` expands through the shell. `CC`
# is `zigCrossCc`, the adapter's `cc` wrapper, which every `CC` handed to a
# configure script must be: on a 32-bit ARM row only the wrapper keeps zig's
# compiler-rt out of a `-shared` link's exports (a library that exports it
# hands its consumers zig's helpers, and they then fail to load against a
# target system's build of that library, which exports none of them).
# It is named by a path relative to the build directory, because OpenSSL
# records its `CC` in `libcrypto.a` (`buildinf.h`) and an absolute path
# would name the checkout. `AR` and `RANLIB` must
# be zig's too, because a GNU `ranlib` on an LLVM-produced archive is not
# guaranteed to agree with the linker that reads it.
#
# The `openssl` command is built for the target as well (the `executable`
# this package declares has to exist in the staged tree). Its link line
# asks for `-latomic`, which zig's musl target has no library for (atomics
# are in compiler-rt), so the plan carries an EMPTY `libatomic.a` made with
# `zig ar rc` after configure and `-L` to it in `LDFLAGS` -- the same
# arrangement `cross_zig` makes for cargo's `openssl-sys` link.
#
# A target no adapter claims is refused by name: a `--target` for which the
# catalog has no C toolchain must not produce a host build under a cross
# build's identity.
#
# On a 32-bit ARM hard-float row every assembly object must declare the
# hard-float procedure call standard, or the build's object check refuses it
# (`Tag_FP_arch` present, `Tag_ABI_VFP_args` absent: a base-PCS object
# compiled for an FPU). The compiler writes that build attribute into the
# objects it compiles from C, but LLVM's integrated assembler does not
# write it for an assembly file, whatever `-mfloat-abi` says. Zig 0.13
# (LLVM 18) wrote no `Tag_FP_arch` for OpenSSL's `linux-armv4` perlasm
# objects, so the check passed them; zig 0.14 (LLVM 19) writes
# `Tag_FP_arch: VFPv3` for all 15 of them, and the check refuses every one.
# Their code follows the hard-float PCS (it passes no floating-point
# arguments), so the attribute states a fact. The plan supplies it: a header
# in the build directory holding `.eabi_attribute 28, 1` (`Tag_ABI_VFP_args`:
# VFP registers), guarded by `__ASSEMBLER__`, `__arm__` and
# `__ARM_PCS_VFP` so that C sources, aarch64 and a soft-float compiler see
# nothing, and `CPPFLAGS=-include <header>`, which OpenSSL passes to every
# compile, `.S` files included. `Configure` takes `CPPFLAGS` from the
# environment and records it in `buildinf.h`, so the `compiler:` string of
# `libcrypto.a` names the header -- by the relative name, like the `cc`
# wrapper, so nothing in it names the checkout. It must reach `Configure`:
# the Makefile's own `CPPFLAGS=` line overrides one set for `make` alone.
# ---------------------------------------------------------------------------

type
  OpensslBuildPlan* = object
    configureOptions*: seq[string]
    extraEnv*: seq[(string, string)]
    postConfigureCommands*: seq[string]

proc opensslHostTarget*(): string =
  if hostOS == "macosx":
    if hostCPU == "arm64": "darwin64-arm64-cc"
    else: "darwin64-x86_64-cc"
  else:
    if hostCPU == "arm64" or hostCPU == "aarch64": "linux-aarch64"
    else: "linux-x86_64"

const OpensslBuildDir* = "build"
  ## The build directory `autotools_package` configures and makes in,
  ## relative to the project root (keyed by the target, `targetKeyedDir`).

proc opensslZigWrapperDir*(projectRoot, rustTriple: string): string =
  ## The `cross_zig` wrapper directory for `rustTriple`, relative to the
  ## build directory of the active target: the path `Configure` and `make`
  ## reach the `cc` wrapper by, and that `libcrypto.a` records.
  relativePath(zigCrossWrapperDir(projectRoot, rustTriple),
    projectRoot / targetKeyedDir(OpensslBuildDir))

const
  OpensslArmHardFloatPcsHeader* = "repro-arm-hard-float-pcs.h"
    ## The header a 32-bit ARM hard-float build includes into every compile,
    ## written into the build directory and named relative to it (`make`
    ## runs every compile there).
  OpensslArmHardFloatPcsHeaderText* =
    "#if defined(__ASSEMBLER__) && defined(__arm__) && defined(__ARM_PCS_VFP)\n" &
    ".eabi_attribute 28, 1\n" &
    "#endif\n"
    ## Its text: `Tag_ABI_VFP_args` = 1 (VFP registers) for an assembly
    ## file compiled for the hard-float PCS, nothing for anything else.

proc opensslArmHardFloatTarget*(t: ZigCrossTarget): bool =
  ## Whether `t` is a 32-bit ARM row with the hard-float PCS: OpenSSL's
  ## `linux-armv4` and a zig ABI of `eabihf` (`gnueabihf.2.38` counts; the
  ## part after the dot is the glibc version).
  let parts = t.zigTarget.split('-')
  t.opensslTarget == "linux-armv4" and parts.len >= 3 and
    parts[2].split('.')[0].endsWith("eabihf")

proc opensslBuildPlan*(ct: CrossTarget; atomicStubDir = "";
                        wrapperDir = ""): OpensslBuildPlan =
  ## The configure options, environment and post-configure commands for
  ## `ct`. Pure, so the recipe test drives it with the adapters directly.
  ## `atomicStubDir` is where the empty `libatomic.a` of a zig target is
  ## written (the recipe passes its build directory). `wrapperDir` is the
  ## directory of the `cross_zig` wrappers for a zig target, relative to the
  ## build directory (`opensslZigWrapperDir`); a zig target requires it.
  if ct.isNative:
    result.configureOptions = @[
      opensslHostTarget(),
      "shared",
      "no-tests",
      "no-docs",
      "--release",
    ]
    return
  if not isZigCrossTarget(ct):
    raise newException(ValueError,
      "openssl: no C toolchain is known for the target '" & ct.triple &
      "' (the catalog builds OpenSSL for the zig targets of " &
      "repro_dsl_stdlib/adapters/cross_zig); build natively or add the " &
      "target to the adapter")
  if wrapperDir.len == 0:
    raise newException(ValueError, "openssl: a zig target (" & ct.triple &
      ") needs the directory of the cross_zig wrappers, whose `cc` is the " &
      "build's CC")
  let t = zigCrossTarget(ct.triple)
  result.configureOptions = @[
    t.opensslTarget,
    "no-shared",
    "no-tests",
    "no-docs",
    "no-async",
    "no-engine",
    "no-dso",
    # `lib`, never `lib64`: the consumer names `<prefix>/lib` through the
    # install mirror and `openssl-sys` probes `lib` first.
    "--libdir=lib",
    # Reproducible across checkouts: `Configure` compiles its prefix
    # (`OPENSSLDIR`, `MODULESDIR`, …) and its own compiler command line
    # (`buildinf.h`) into `libcrypto.a`, and a consumer links them into
    # its binary. The prefix is the convention's checkout-independent
    # `/usr` (installed through DESTDIR), the OpenSSL directory is where
    # the target's distribution keeps it, and the compiler (the `cc`
    # wrapper) and the atomic stub are reached by paths relative to the
    # build directory. The last thing that names the
    # checkout is debug information: zig's driver emits DWARF by default,
    # and each compile unit's `DW_AT_comp_dir` is the build directory (932
    # in `libcrypto.a`, measured at 8d4f448). `CC` therefore carries `-g0`.
    # The interim armv7 recipe deferred it because it moved a published
    # digest; this recipe is the change that moves that digest anyway.
    "--openssldir=/etc/ssl",
    "--release",
  ]
  result.extraEnv = @[
    ("CC", zigCrossCc(wrapperDir) & " -g0"),
    ("AR", "zig ar"),
    ("RANLIB", "zig ranlib"),
    # `util/mkbuildinf.pl` writes `built on: <gmtime>` into `buildinf.h`
    # (`OpenSSL_version(OPENSSL_BUILT_ON)`), taking the time of the build
    # unless `SOURCE_DATE_EPOCH` is set, "even if it's zero"
    # (https://reproducible-builds.org/specs/source-date-epoch/). Every
    # build of this library, and of each binary that links it (vaultwarden's
    # digest), would otherwise differ by the minute it ran. Zero names the
    # epoch, a date no build ran on, so the string says nothing false.
    ("SOURCE_DATE_EPOCH", "0"),
  ]
  # The `openssl` command links zig's own libc and compiler-rt objects,
  # which zig compiles at link time with DWARF whatever `CC` says, so their
  # `comp_dir` (the build directory) reaches the binary. The libraries are
  # archives and never pass through this link.
  var ldflags = "-Wl,--strip-debug"
  if atomicStubDir.len > 0:
    ldflags = "-L" & atomicStubDir & " " & ldflags
  result.extraEnv.add(("LDFLAGS", ldflags))
  if atomicStubDir.len > 0:
    result.postConfigureCommands.add(
      "mkdir -p " & quoteShell(atomicStubDir) & " && zig ar rc " &
        quoteShell(atomicStubDir / "libatomic.a"))
  if opensslArmHardFloatTarget(t):
    # The hard-float PCS attribute of the assembly objects (module header).
    # Written after `Configure`, whose compiler runs (the predefined macros,
    # its probes) take `CC` alone, never `CPPFLAGS`, and before `make`.
    result.extraEnv.add(("CPPFLAGS", "-include " & OpensslArmHardFloatPcsHeader))
    result.postConfigureCommands.add(
      "printf '%s' " & quoteShell(OpensslArmHardFloatPcsHeaderText) & " > " &
        quoteShell(OpensslArmHardFloatPcsHeader))

# ---------------------------------------------------------------------------
# Package declaration
# ---------------------------------------------------------------------------

package opensslSource:
  ## From-source openssl — thirtieth M9.H/I/K production recipe and the
  ## SECOND recipe in the corpus to drive a CUSTOM (non-autotools,
  ## non-meson, non-cmake) ``./Configure`` script through the abstract
  ## ``configureFlags:`` channel (zlib was the first this batch).
  ## openssl ships TWO library artifacts from a single ``Configure`` +
  ## ``make`` invocation (``libcrypto`` + ``libssl``) — matching the
  ## wayland / pango two-library precedent.
  ##
  ## Tier-2b c_cpp_autotools convention consumer (custom-configure
  ## flavour): the convention layer reads the ``fetch:`` block
  ## (registered via ``registeredFetchSpec``) and the
  ## ``configureFlags:`` block (registered via ``registeredBuildFlags``
  ## on the ``"configure"`` channel) and lowers them into fetch +
  ## configure BuildActions wired with the right URL + hash + flags.
  ## Two library artifact recipe.

  versions:
    ## Pinned upstream tag. ``sourceUrl`` records the canonical
    ## github.com release tarball URL so a future maintainer running
    ## ``repro update-source`` can re-fetch from upstream; the live
    ## ``fetch:`` block below points at the vendored copy for
    ## deterministic offline test reproduction.
    ##
    ## ``sourceRepository`` points at the canonical GitHub project
    ## that hosts the openssl source tree.
    "3.5.9":
      sourceRevision = "openssl-3.5.9"
      sourceUrl = "https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz"
      sourceRepository = "https://github.com/openssl/openssl"

  fetch:
    ## The upstream release tarball; its sha256 is verified against the
    ## release's published checksum and OpenSSL's signature (see the
    ## header).
    url: "https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz"
    sha256: "603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a"
    extractStrip: 1

  nativeBuildDeps:
    ## make is the build-system driver — openssl's custom Perl
    ## ``./Configure`` emits a ``Makefile`` that ``make`` then drives.
    "make"
    ## gcc is the host C toolchain — openssl is C99 with assembly
    ## fast-paths for SHA / AES / EC primitives.
    "gcc >=11"
    ## zig is the C toolchain of a cross build (`opensslBuildPlan`): one
    ## driver for every static-musl appliance target. Declared
    ## unconditionally because dependency blocks resolve their `when`s at
    ## compile time, not from the solved target; a native build has it on
    ## PATH and never runs it.
    "zig >=0.13 <0.14"
    ## perl is required by openssl's ``./Configure`` script (the
    ## Configure script IS a Perl script) plus a number of asm
    ## generators in the build that emit AT&T-syntax assembly for the
    ## crypto fast-paths.
    "perl >=5.32"

  buildDeps:
    ## zlib is consumed by openssl's TLS record compression layer
    ## (historical, now off-by-default but still built unless explicitly
    ## disabled with ``no-comp``). The sibling ``zlibSource`` recipe
    ## vendors a compatible version.
    "zlib >=1.2.11"

  config:
    ## No prefix lifted from `configureFlags:`; flags inlined in the `build:` block.
    discard
  executable openssl:
    ## ``/usr/bin/openssl`` — the openssl CLI binary qt6-base + other
    ## downstream recipes consume at build time as a tool (the
    ## ``openssl`` tool resolution channel looks for a binary named
    ## ``openssl`` at ``.repro/output/openssl/openssl``). M9.R.15a.5
    ## registered the artifact so the M9.K artifact registry routes
    ## the staged binary there.
    discard

  library libCrypto:
    ## ``libcrypto.so`` — the cryptography primitive library
    ## (symmetric ciphers, asymmetric ciphers, hash functions, random
    ## number generators, ASN.1 encoders). Consumed independently by
    ## kwallet, polkit's nonce generator, and the kernel's IMA layer.
    ## The upstream SONAME ``crypto`` is PascalCased to ``libCrypto``
    ## per the libGlib2 / libExpat precedent of preserving the
    ## canonical ``lib`` prefix while PascalCasing the SONAME body.
    ## v1 records the artifact only; the per-artifact build body lands
    ## in M9.L when the convention's make-spawn + install-glue closes.
    discard

  library libSsl:
    ## ``libssl.so`` — the TLS + DTLS protocol implementation layered
    ## on top of libcrypto. Consumed by QtNetwork, glib2's GIO TLS
    ## streams, and systemd-resolved's DNS-over-TLS layer. The upstream
    ## SONAME ``ssl`` is PascalCased to ``libSsl`` per the libGlib2 /
    ## libExpat precedent. v1 records the artifact only.
    discard

  build:
    ## M9.R.5b — explicit `build:` block constructed from the lifted `config:` values + the inlined verbatim flags. Calls the M9.R.2b high-level `autotools_package(...)` constructor.
    ##
    ## M9.R.15a.3 — openssl's configure entry-point is the upper-case
    ## Perl-driven ``./Configure`` (not the lower-case ``./configure``
    ## that vanilla autotools projects ship); pass
    ## ``configureScriptName = "Configure"`` so the out-of-tree
    ## driver builds ``../src/Configure ...`` instead of the default
    ## ``../src/configure ...`` (which doesn't exist in the openssl
    ## tarball and trips the build with ``No such file or directory``).
    setCurrentOwningPackageOverride("opensslSource")
    try:
      # The active target decides the plan (see the module header).
      # The stub directory is RELATIVE to the build directory (where
      # configure and make run): an absolute path here would be recorded
      # in `libcrypto.a`'s command line and name the checkout.
      # The wrappers are reached the same way, for the same reason.
      let ct = activeCrossTarget()
      let plan = opensslBuildPlan(ct, atomicStubDir = "zig-atomic-stub",
        wrapperDir = (if isZigCrossTarget(ct):
          opensslZigWrapperDir(activeProviderProjectRoot(), ct.triple)
          else: ""))
      let pkg = autotools_package(srcDir = "./src",
                                  buildDir = OpensslBuildDir,
                                  configureOptions = plan.configureOptions,
                                  configureScriptName = "Configure",
                                  extraEnv = plan.extraEnv,
                                  postConfigureCommands = plan.postConfigureCommands)
      discard pkg.executable("openssl")
      discard pkg.library("libCrypto")
      discard pkg.library("libSsl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## TODO(M9.R.5b): derive runtime closure from pkg-config /
    ## DT_NEEDED inspection of the linked artifacts. Empty until
    ## the M9.R.5b per-recipe pass populates per-output ELF
    ## interrogation.
    discard

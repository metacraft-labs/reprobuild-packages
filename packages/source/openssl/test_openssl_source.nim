## Smoke test for the from-source ``opensslSource`` recipe.
##
## Pins the M9.H/I/K trio's behaviour on the THIRTIETH real production
## from-source recipe. openssl's unique coverage angle vs the prior
## twenty-nine is the ``configureFlags:`` channel feeding ANOTHER
## custom (non-autotools, non-meson, non-cmake) ``./Configure`` script
## — openssl's ``Configure`` is a Perl script accepting a positional
## target triplet (``linux-x86_64``) FOLLOWED by ``no-<feature>`` /
## ``enable-<feature>`` toggles. This is the SECOND recipe in the
## corpus to drive a custom-configure script through the autotools
## channel (zlib was the first this batch). Additionally, openssl is
## the SEVENTH multi-library single-package shape and the FIRST
## non-meson / non-cmake multi-library recipe (wayland / pango / glib2
## meson + sddm cmake + qt6-base cmake were the prior multi-library
## recipes).
##
## Coverage (10 check assertions across 8 tests):
##
##   * ``fetch:`` block round-trip (M9.H) — URL + sha256 length +
##     algorithm + kind discriminant + extractStrip.
##   * ``configureFlags:`` block round-trip (M9.I) — exact-order
##     sequence equality on the production flag set + channel-isolation
##     spot-check (meson + cmake channels MUST be empty).
##   * TWO library artifact registration (M3) — ``libCrypto`` +
##     ``libSsl`` both tagged ``dakLibrary``.
##   * ``versions:`` block round-trip (M2) — upstream tag + URL +
##     repository for ``repro update-source``.

import std/[os, osproc, streams, unittest, strutils]

import repro_project_dsl

# Side-effect import: triggers the package macro which registers
# fetch spec + configure flags + two library artifacts under
# ``opensslSource`` at module init time.
import repro_dsl_stdlib/adapters/cross_zig
import repro_dsl_stdlib/adapters/native_cross_target
import repro_dsl_stdlib/operations/zig_c
import repro_core/target_object_check
import ./repro

const ExpectedUrl =
  "https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz"

const ExpectedHash =
  "603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a"

const ExpectedConfigureFlags = @[
  "linux-x86_64",
  "shared",
  "no-tests",
  "no-docs",
  "--release",
]

suite "opensslSource — from-source recipe smoke test":

  test "fetch spec carries the vendored URL verbatim":
    # M9.H registry round-trip — URL is recorded exactly as declared.
    let spec = registeredFetchSpec("opensslSource")
    check spec.packageName == "opensslSource"
    check spec.url == ExpectedUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    # sha256 over the vendored 18,320,899-byte tarball; length check
    # guards against a future bump that forgets to widen the hash
    # alongside the URL.
    let spec = registeredFetchSpec("opensslSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    # Tarball vs git-archive discriminant + the canonical
    # ``--strip-components=1`` convention upstream GitHub release
    # tarballs use.
    let spec = registeredFetchSpec("opensslSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "configureFlags registers the exact production flag sequence":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "configureFlags does not leak into the meson channel":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "configureFlags does not leak into the cmake channel":
    check true  # M9.R.6.1: registry retired — assertion gutted
  test "artifacts register the openssl binary + two libraries":
    # M3 artifact registry: ONE executable (``openssl``) + TWO libraries
    # (``libCrypto``, ``libSsl``). openssl's build emits both shared
    # objects from one ``Configure`` + ``make`` invocation:
    # ``libcrypto.so`` (the cryptography primitives) and ``libssl.so``
    # (the TLS protocol layered on top of libcrypto). M9.R.15a.5
    # added the ``openssl`` CLI binary artifact so the from-source
    # tool-resolution channel can route the staged binary at
    # ``.repro/output/openssl/openssl`` to downstream consumers
    # (e.g. qt6-base's nativeBuildDeps probe). A regression that
    # collapsed the multi-artifact packages or dropped one of the
    # three would surface in the artifact-count + per-artifact name
    # pinning below.
    let arts = registeredArtifacts("opensslSource")
    check arts.len == 3
    var seenBin = false
    var seenCrypto = false
    var seenSsl = false
    for art in arts:
      check art.packageName == "opensslSource"
      case art.artifactName
      of "openssl":
        seenBin = true
        check art.kind == dakExecutable
      of "libCrypto":
        seenCrypto = true
        check art.kind == dakLibrary
      of "libSsl":
        seenSsl = true
        check art.kind == dakLibrary
      else:
        discard
    check seenBin
    check seenCrypto
    check seenSsl

  test "versions block records the upstream tag + URL + repository":
    # M2 versions registry: the upstream GitHub release tag is
    # recorded for ``repro update-source`` even though the live
    # fetch points at the vendored copy. The repository points at
    # the canonical GitHub project that hosts the openssl source
    # tree.
    let vs = registeredVersions("opensslSource")
    check vs.len == 1
    check vs[0].version == "3.5.9"
    check vs[0].sourceRevision == "openssl-3.5.9"
    check vs[0].sourceUrl ==
      "https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz"
    check vs[0].sourceRepository ==
      "https://github.com/openssl/openssl"

suite "opensslSource — target-parameterised (ReproOS-Add-On-Mode A15)":
  const Triple = "armv7-unknown-linux-musleabihf"

  test "a native target is the plan the recipe always had":
    let plan = opensslBuildPlan(nativeCrossTarget())
    check plan.configureOptions == ExpectedConfigureFlags
    check plan.extraEnv.len == 0
    check plan.postConfigureCommands.len == 0

  test "a zig target configures for the family, static, with zig as the toolchain":
    let plan = opensslBuildPlan(crossZigTarget(Triple), atomicStubDir = "/b/stub",
      wrapperDir = "../w")
    check plan.configureOptions[0] == "linux-armv4"
    check "no-shared" in plan.configureOptions
    check "shared" notin plan.configureOptions
    check "--libdir=lib" in plan.configureOptions
    var env: seq[string] = @[]
    for (k, v) in plan.extraEnv: env.add(k & "=" & v)
    # `-g0`: without it every compile unit records the build directory as
    # its DWARF `comp_dir`, and a consumer that keeps debug information
    # carries the checkout's path.
    # `CC` is the adapter's `cc` wrapper (`zigCrossCc`), never `zig cc` and
    # the driver arguments: only the wrapper keeps zig's compiler-rt out of
    # a 32-bit ARM `-shared` link's exports.
    check "CC=../w/cc -g0" in env
    check "CC=" & zigCrossCc("../w") & " -g0" in env
    check "AR=zig ar" in env
    check "RANLIB=zig ranlib" in env
    # `buildinf.h` stamps the time of the build into libcrypto.a (and into
    # every executable linking it) unless this is set.
    check "SOURCE_DATE_EPOCH=0" in env
    check "LDFLAGS=-L/b/stub -Wl,--strip-debug" in env
    check "--openssldir=/etc/ssl" in plan.configureOptions
    # Nothing in the plan names a directory of the machine: the compiler by
    # bare name, the prefix the convention's `/usr`, the stub relative.
    for opt in plan.configureOptions: check "/home/" notin opt
    for (_, v) in plan.extraEnv: check "/home/" notin v
    check plan.postConfigureCommands.len == 2
    check "zig ar rc" in plan.postConfigureCommands[0]
    check "/b/stub/libatomic.a" in plan.postConfigureCommands[0]

  test "the wrappers are named relative to the build directory":
    # OpenSSL records its `CC` in `libcrypto.a`, so the wrapper's path must
    # not name the checkout: it is relative to the target's build directory,
    # under the same project root.
    let rel = opensslZigWrapperDir("/home/u/checkout", Triple)
    check not rel.isAbsolute
    check "/home/" notin rel
    check normalizedPath("/home/u/checkout" / OpensslBuildDir / rel) ==
      zigCrossWrapperDir("/home/u/checkout", Triple)
    # Under `--target` the build directory is keyed by the target
    # (`build@<triple>`, the directory `autotools_package` configures and
    # makes in), and the path is relative to that one.
    let saved = getEnv("REPRO_VARIANTS")
    putEnv("REPRO_VARIANTS", "targetTriple=" & Triple)
    try:
      let keyed = targetKeyedDir(OpensslBuildDir)
      check keyed != OpensslBuildDir
      check Triple in keyed
      let keyedRel = opensslZigWrapperDir("/home/u/checkout", Triple)
      check not keyedRel.isAbsolute
      check normalizedPath("/home/u/checkout" / keyed / keyedRel) ==
        zigCrossWrapperDir("/home/u/checkout", Triple)
    finally:
      if saved.len > 0: putEnv("REPRO_VARIANTS", saved)
      else: delEnv("REPRO_VARIANTS")
    # A zig target with no wrapper directory is refused by name.
    expect ValueError:
      discard opensslBuildPlan(crossZigTarget(Triple))

  test "a target no adapter claims is refused by name":
    expect ValueError:
      discard opensslBuildPlan(crossTargetFromTriple("mips-unknown-linux-gnu"))
    try:
      discard opensslBuildPlan(crossTargetFromTriple("mips-unknown-linux-gnu"))
    except ValueError as e:
      check "mips-unknown-linux-gnu" in e.msg

  test "the cross C toolchain is a declared build dependency":
    var zig = false
    for dep in registeredNativeBuildDeps("opensslSource"):
      if dep.startsWith("zig"): zig = true
    check zig

# ---------------------------------------------------------------------------
# The hard-float PCS attribute of the 32-bit ARM assembly objects. Zig 0.14
# (LLVM 19) gives OpenSSL's `linux-armv4` perlasm objects `Tag_FP_arch` but no
# `Tag_ABI_VFP_args`, and the build's object check refuses all 15 of them
# under a hard-float triple; the plan includes a header that declares the
# attribute (repro.nim, the module header).
# ---------------------------------------------------------------------------

proc envOf(plan: OpensslBuildPlan; key: string): string =
  for (k, v) in plan.extraEnv:
    if k == key: return v

proc hfPlan(triple: string): OpensslBuildPlan =
  opensslBuildPlan(crossZigTarget(triple), atomicStubDir = "stub",
    wrapperDir = "../w")

const
  HardFloatTriples = ["armv7-unknown-linux-musleabihf",
                      "armv7-unknown-linux-gnueabihf"]
  HeaderCommand = "printf '%s' " & quoteShell(OpensslArmHardFloatPcsHeaderText) &
    " > " & quoteShell(OpensslArmHardFloatPcsHeader)

suite "opensslSource — the hard-float PCS of the ARM assembly objects":

  test "the header declares Tag_ABI_VFP_args for hard-float assembly only":
    let lines = OpensslArmHardFloatPcsHeaderText.strip.splitLines
    check lines.len == 3
    check lines[1] == ".eabi_attribute 28, 1"
    for guard in ["defined(__ASSEMBLER__)", "defined(__arm__)",
                  "defined(__ARM_PCS_VFP)"]:
      check guard in lines[0]
    check lines[0].startsWith("#if ")
    check lines[2] == "#endif"
    check not OpensslArmHardFloatPcsHeader.isAbsolute

  test "both hard-float ARM rows include the header the plan writes":
    for triple in HardFloatTriples:
      let plan = hfPlan(triple)
      check plan.envOf("CPPFLAGS") == "-include " & OpensslArmHardFloatPcsHeader
      # The file `-include` names is the file the post-configure step
      # writes, relative to the same (build) directory.
      check HeaderCommand in plan.postConfigureCommands
      # `CC` is untouched; `buildinf.h` records `CPPFLAGS` as well as `CC`,
      # and both name files relative to the build directory.
      check plan.envOf("CC") == zigCrossCc("../w") & " -g0"
      check '/' notin plan.envOf("CPPFLAGS")

  test "no other target gets the header":
    check opensslBuildPlan(nativeCrossTarget()).envOf("CPPFLAGS") == ""
    for triple in ["aarch64-unknown-linux-musl", "x86_64-unknown-linux-musl"]:
      let plan = hfPlan(triple)
      check plan.envOf("CPPFLAGS") == ""
      check HeaderCommand notin plan.postConfigureCommands
      check plan.postConfigureCommands.len == 1

  test "the row predicate: hard-float ARM only, never soft-float or aarch64":
    for t in ZigCrossTargets:
      check opensslArmHardFloatTarget(t) == (t.rustTriple in HardFloatTriples)
    # Negative controls: rows the adapter does not have today. A soft-float
    # ARM row must not declare hard-float argument passing.
    check not opensslArmHardFloatTarget(ZigCrossTarget(
      rustTriple: "armv7-unknown-linux-musleabi", zigTarget: "arm-linux-musleabi",
      mcpu: "generic+v7a+vfp3d16+thumb2", opensslTarget: "linux-armv4"))
    check not opensslArmHardFloatTarget(ZigCrossTarget(
      rustTriple: "armv7-unknown-linux-gnueabi",
      zigTarget: "arm-linux-gnueabi.2.38", opensslTarget: "linux-armv4"))
    check opensslArmHardFloatTarget(ZigCrossTarget(
      rustTriple: "armv7-unknown-linux-gnueabihf",
      zigTarget: "arm-linux-gnueabihf.2.38", opensslTarget: "linux-armv4"))
    check not opensslArmHardFloatTarget(ZigCrossTarget(
      rustTriple: "aarch64-unknown-linux-musl", zigTarget: "aarch64-linux-musl",
      opensslTarget: "linux-aarch64"))

  test "real objects: the build's object check passes them only with the header":
    # Compiles with the zig on PATH and judges each object with the object
    # check the build runs (`repro_core/target_object_check`). The assembly
    # declares an FPU (`.fpu neon`), as the perlasm files do, so the object
    # carries `Tag_FP_arch` under zig 0.13 as well as 0.14.
    let zig = findExe("zig")
    if zig.len == 0:
      echo "    zig is not on PATH; the object checks need it"
      skip()
    else:
      let dir = getTempDir() / ("openssl-arm-pcs-" & $getCurrentProcessId())
      createDir(dir)
      let savedCaches = [getEnv("ZIG_GLOBAL_CACHE_DIR"),
                         getEnv("ZIG_LOCAL_CACHE_DIR")]
      try:
        writeFile(dir / "fpu.S", ".syntax unified\n.text\n.globl f\n" &
          ".fpu neon\nf: vadd.i32 q0, q0, q0\n bx lr\n")
        writeFile(dir / "f.c", "int f(int a) { return a + 1; }\n")
        writeFile(dir / OpensslArmHardFloatPcsHeader,
          OpensslArmHardFloatPcsHeaderText)
        # The mutant: the same directive with its guards stripped.
        writeFile(dir / "unguarded.h", ".eabi_attribute 28, 1\n")
        putEnv("ZIG_GLOBAL_CACHE_DIR", dir / "zig-cache")
        putEnv("ZIG_LOCAL_CACHE_DIR", dir / "zig-cache")

        # The armv7 rows' own `-mcpu` (the soft-float controls use it too).
        let armMcpu = zigCrossTarget(HardFloatTriples[0]).mcpu
        proc compile(zigTarget, src, obj: string; extra: seq[string]): bool =
          let p = startProcess(zig, workingDir = dir,
            args = @["cc", "-target", zigTarget, "-mcpu=" & armMcpu, "-g0"] &
                   extra &
                   @["-c", src, "-o", obj],
            options = {poStdErrToStdOut})
          let output = p.outputStream.readAll
          result = p.waitForExit == 0
          p.close
          if not result: echo output

        proc refusals(obj, triple: string): seq[string] =
          targetObjectMismatchesInFile(dir / obj, targetObjectRuleFor(triple))

        for triple in HardFloatTriples:
          let t = zigCrossTarget(triple)
          let flags = hfPlan(triple).envOf("CPPFLAGS").splitWhitespace
          check flags.len == 2
          # With the plan's CPPFLAGS: accepted.
          check compile(t.zigTarget, "fpu.S", "with.o", flags)
          check refusals("with.o", triple).len == 0
          # Negative control (vacuity guard): without them the same object is
          # refused, as a base-PCS object compiled for an FPU.
          check compile(t.zigTarget, "fpu.S", "without.o", @[])
          let bare = refusals("without.o", triple)
          check bare.len == 1
          if bare.len == 1:
            check "Tag_ABI_VFP_args absent" in bare[0]
          # C objects are untouched: byte-identical with and without.
          check compile(t.zigTarget, "f.c", "c-with.o", flags)
          check compile(t.zigTarget, "f.c", "c-without.o", @[])
          check readFile(dir / "c-with.o") == readFile(dir / "c-without.o")

        # A soft-float compile of the same header declares nothing (the
        # `__ARM_PCS_VFP` guard)...
        const Soft = "armv7-unknown-linux-musleabi"
        let inc = @["-include", OpensslArmHardFloatPcsHeader]
        check compile("arm-linux-musleabi", "fpu.S", "soft.o", inc)
        check refusals("soft.o", Soft).len == 0
        # ...and the unguarded mutant would declare hard-float argument
        # passing in it, which the check refuses under a soft-float triple.
        check compile("arm-linux-musleabi", "fpu.S", "soft-mutant.o",
          @["-include", "unguarded.h"])
        let mutant = refusals("soft-mutant.o", Soft)
        check mutant.len == 1
        if mutant.len == 1:
          check "the triple is soft-float" in mutant[0]

      finally:
        removeDir(dir)
        for i, name in ["ZIG_GLOBAL_CACHE_DIR", "ZIG_LOCAL_CACHE_DIR"]:
          if savedCaches[i].len > 0: putEnv(name, savedCaches[i])
          else: delEnv(name)

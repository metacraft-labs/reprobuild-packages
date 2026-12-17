## Smoke test for the from-source ``glibcSource`` recipe.
##
## Pins the M9.H/I/K trio's behaviour on the FORTY-SECOND real
## production from-source recipe. glibc's unique coverage angle vs
## the prior forty-one is the SEVEN-artifact mixed-kind shape (six
## libraries + one executable for the dynamic linker) — the new
## record-holder for largest single from-source artifact set,
## eclipsing the prior util-linux eight-artifact record because
## glibc's artifacts span the FULL C runtime + the dynamic linker
## itself (the program the kernel hands every dynamically-linked ELF
## at exec time). A regression that collapsed the artifact-name
## partitioning at this cardinality (or mis-tagged any of the seven
## individual kind discriminants) would surface here.
##
## Coverage (≥8 tests with multiple assertions each):
##
##   * ``fetch:`` block round-trip (M9.H) — URL + sha256 length +
##     algorithm + kind discriminant + extractStrip.
##   * Emitted configure flag order, native tool bindings and build environment.
##   * SEVEN artifact registration (M3) — six libraries tagged
##     ``dakLibrary`` (libC + libM + libPthread + libDl + libRt +
##     libCrypt) + one executable tagged ``dakExecutable`` (ldso for
##     the dynamic linker), all in the same package's artifact set.
##   * ``versions:`` block round-trip (M2) — upstream tag + URL +
##     repository for ``repro update-source``.
##   * The vendored upstream fixes (SEC-830: GLIBC-SA-2026-0025,
##     GLIBC-SA-2026-0033 and GLIBC-SA-2026-0029): their recorded sha256s,
##     and the emitted configure script's patch commands run against
##     scratch trees. They apply every fix to a pre-image tree, also when the inherited
##     environment names another git repository; and a tampered patch, an
##     already-patched tree, or a recipe path git cannot use as a
##     discovery ceiling stops the script before its next command, never
##     leaving it running on unpatched source.

import std/[os, osproc, strutils, tempfiles, unittest]

import repro_project_dsl

# Side-effect import: triggers the package macro which registers
# fetch spec + configure flags + six library + one executable
# artifacts under ``glibcSource`` at module init time.
import ./repro

const recipeDir = currentSourcePath.parentDir

proc idx(name: string): int =
  ## Position of the vendored patch NAME in UpstreamPatches.
  for i, patch in UpstreamPatches:
    if patch.file.endsWith(name):
      return i
  raise newException(KeyError, "no upstream patch " & name)

proc patchText(name: string): string =
  readFile(recipeDir / UpstreamPatches[idx(name)].file)

proc fileSha256(path: string): string =
  let (output, code) = execCmdEx("sha256sum " & quoteShell(path))
  doAssert code == 0, output
  output.splitWhitespace()[0]

when defined(reproProviderMode):
  import repro_core

  proc emittedActions(): seq[BuildActionDef] =
    let projectRoot = currentSourcePath.parentDir
    let package = PackageDef(
      packageName: "glibcSource", sourceFile: projectRoot / "repro.nim",
      hasDevEnv: false, devEnvBodyHash: "", toolUses: @[])
    let request = ProviderGraphRequest(
      kind: prkGraphInvocation, providerArtifactId: "test-provider",
      entryPointId: "glibcSource.root", entryPointBodyHash: "test-body",
      reason: girExplicitUserRequest, arguments: projectRoot,
      namespace: "project")
    let fragment = buildPackageFragment(package, request,
      proc() = buildGlibcSourcePackage(), includeDefault = false)
    for node in fragment.nodes:
      if node.kind == gnkAction:
        result.add(decodeBuildActionPayload(toBytes(node.payload)))

  proc configureAction(actions: seq[BuildActionDef]): BuildActionDef =
    for action in actions:
      if action.commandStatsId == "autotools_package.configure":
        return action
    raise newException(ValueError, "glibc configure action is missing")

  proc actionById(actions: seq[BuildActionDef]; id: string): BuildActionDef =
    for action in actions:
      if action.id == id:
        return action
    raise newException(ValueError, "glibc action is missing: " & id)

  proc configureScript(action: BuildActionDef): string =
    for arg in action.call.arguments:
      if arg.name == "argv":
        let argv = arg.encodedValue.split("\x1f")
        if argv.len >= 3:
          return argv[2]
    raise newException(ValueError, "glibc configure command is missing")

# Keep this fixture aligned with the source runtime used by the image.
const ExpectedUrl =
  "https://ftp.gnu.org/gnu/glibc/glibc-2.42.tar.xz"

const ExpectedHash =
  "d1775e32e4628e64ef930f435b67bb63af7599acb6be2b335b9f19f16509f17f"

const ExpectedConfigureFlags = @[
  "--disable-werror",
  "--enable-bind-now",
  "--enable-stack-protector=strong",
  "--enable-kernel=4.19",
  "--without-selinux",
]

suite "glibcSource — from-source recipe smoke test":

  test "fetch spec carries the upstream URL verbatim":
    # M9.H registry round-trip — URL is recorded exactly as declared.
    let spec = registeredFetchSpec("glibcSource")
    check spec.packageName == "glibcSource"
    check spec.url == ExpectedUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    # The release tarball hash must move in lockstep with its URL.
    let spec = registeredFetchSpec("glibcSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    # Tarball vs git-archive discriminant + the canonical
    # ``--strip-components=1`` convention upstream ftp.gnu.org release
    # tarballs use.
    let spec = registeredFetchSpec("glibcSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "declares build-machine tools and target Linux headers":
    let dependencies = registeredAuthoredNativeBuildDeps("glibcSource")
    for tool in ["awk", "diff", "gzip", "python3 >=3.9", "sha256sum",
        "git >=2.32", "env", "dirname", "grep"]:
      check tool in dependencies
    check registeredBuildDeps("glibcSource") == @["linux-headers >=4.19"]

  when defined(reproProviderMode):
    test "configure action preserves the production flag order":
      let script = emittedActions().configureAction().configureScript()
      var previous = -1
      for flag in ExpectedConfigureFlags:
        let position = script.find(flag)
        check position > previous
        previous = position

    test "configure make and install bind native tools and build environment":
      let actions = emittedActions()
      for action in [actions.configureAction(),
          actions.actionById("autotools-make-build-glibcSource-build"),
          actions.actionById("autotools-make-install-glibcSource-build")]:
        require action.toolIdentityRefKinds.len == action.toolIdentityRefs.len
        for tool in ["awk", "diff", "gzip", "python3", "sha256sum", "git",
            "env", "dirname", "grep"]:
          let index = action.toolIdentityRefs.find(tool)
          require index >= 0
          check action.toolIdentityRefKinds[index] == tirkNative
        let headersIndex = action.toolIdentityRefs.find("linux-headers")
        require headersIndex >= 0
        check action.toolIdentityRefKinds[headersIndex] == tirkBuild
        check ("AWK", "awk") in action.env
        check ("CFLAGS", "-O2 -g") in action.env
        check ("NIX_HARDENING_ENABLE",
          "bindnow format libcxxhardeningfast pic relro " &
          "stackclashprotection strictflexarrays1 strictoverflow " &
          "zerocallusedregs") in action.env

  test "artifacts register six libraries + one executable with correct kinds":
    # M3 artifact registry: libC + libM + libPthread + libDl + libRt +
    # libCrypt are tagged ``dakLibrary`` while ldso is tagged
    # ``dakExecutable``. The unique coverage of THIS recipe is the
    # SEVEN-artifact mixed-kind shape spanning the full C runtime + the
    # dynamic linker itself. A regression that flattened the kind
    # discriminator would mis-route the M9.L install path (``lib/``
    # vs ``bin/``); a regression that collapsed the artifact-name
    # partitioning at the seven-artifact cardinality would not produce
    # seven distinct entries with the expected names below.
    let arts = registeredArtifacts("glibcSource")
    check arts.len == 7
    var seenLibC = false
    var seenLibM = false
    var seenLibPthread = false
    var seenLibDl = false
    var seenLibRt = false
    var seenLibCrypt = false
    var seenLdso = false
    for art in arts:
      check art.packageName == "glibcSource"
      case art.artifactName
      of "libC":
        seenLibC = true
        check art.kind == dakLibrary
      of "libM":
        seenLibM = true
        check art.kind == dakLibrary
      of "libPthread":
        seenLibPthread = true
        check art.kind == dakLibrary
      of "libDl":
        seenLibDl = true
        check art.kind == dakLibrary
      of "libRt":
        seenLibRt = true
        check art.kind == dakLibrary
      of "libCrypt":
        seenLibCrypt = true
        check art.kind == dakLibrary
      of "ldso":
        seenLdso = true
        check art.kind == dakExecutable
      else:
        discard
    check seenLibC
    check seenLibM
    check seenLibPthread
    check seenLibDl
    check seenLibRt
    check seenLibCrypt
    check seenLdso

  test "versions block records the upstream tag + URL + repository":
    # M2 versions registry: the upstream ftp.gnu.org release tag is
    # recorded for ``repro update-source``. The repository points at the
    # canonical sourceware.org git mirror that hosts the glibc source
    # tree.
    let vs = registeredVersions("glibcSource")
    check vs.len == 1
    check vs[0].version == "2.42"
    check vs[0].sourceRevision == "glibc-2.42"
    check vs[0].sourceUrl ==
      "https://ftp.gnu.org/gnu/glibc/glibc-2.42.tar.xz"
    check vs[0].sourceRepository ==
      "https://sourceware.org/git/glibc.git"

  test "ldconfig uses the guarded observable dynamic link patch":
    const recipeSource = staticRead("./repro.nim")
    const patchSource = staticRead("./patches/enable-dynamic-ldconfig.py")
    const comparatorSource = staticRead("./patches/ldconfig-cache-libcmp.c")
    check recipeSource.contains(
      "python3 ./patches/enable-dynamic-ldconfig.py ./src")
    check recipeSource.contains("srcPatches = glibcSourcePatches")
    check not recipeSource.contains("makeVars = @[\"others-static=sln\"]")
    check patchSource.contains("others-static\\t+= ldconfig")
    check patchSource.contains("CFLAGS-ldconfig.c += -DNO_HIDDEN")
    check patchSource.contains("ldconfig-cache-libcmp")
    check comparatorSource.contains("_dl_cache_libcmp")
    check recipeSource.contains(
      "postConfigureCommands = @[\"mkdir -p elf\"]")

  test "upstream patches are the recorded upstream fixes":
    check UpstreamPatches.len == 32
    # Apply order (see the header).
    const applyOrder = [
      "glibc-2.42-language-path.patch",
      "glibc-2.42-output-charset-secure.patch",
      "glibc-2.42-strfmon-justification.patch",
      "glibc-2.42-cp1255-mb-cur-max.patch",
      "glibc-2.42-iso-2022-cn-ext-so.patch",
      "glibc-2.42-memalign-alignment.patch",
      "glibc-2.42-scanf-mc-allocation.patch",
      "glibc-2.42-tdelete-stack.patch",
      "glibc-2.42-fopen-ccs-empty.patch",
      "glibc-2.42-wscanf-terminator.patch",
      "glibc-2.42-origin-secure.patch",
      "glibc-2.42-ns-sprintrrf-unknown.patch",
      "glibc-2.42-ns-sprintrrf-rdata.patch",
      "glibc-2.42-regexec-copy-regs.patch",
      "glibc-2.42-shift-jisx0213-pending.patch",
      "glibc-2.42-euc-jisx0213-pending.patch",
      "glibc-2.42-resolv-search-truncation.patch",
      "glibc-2.42-nscd-alloca.patch",
      "glibc-2.42-regex-allocation-failure.patch",
      "glibc-2.42-glob-allocation-failure.patch",
      "glibc-2.42-wordexp-reuse.patch",
      "glibc-2.42-wordexp-tilde.patch",
      "glibc-2.42-wordexp-append.patch",
      "glibc-2.42-ungetwc-wide-stream.patch",
      "glibc-2.42-getnetbyaddr-default-network.patch",
      "glibc-2.42-dns-ptr-record-count.patch",
      "glibc-2.42-dns-ptr-hostname-check.patch",
      "glibc-2.42-ibm1390-pending.patch",
      "glibc-2.42-jisx0213-progress-test.patch",
      "glibc-2.42-ibm1390-combining.patch",
      "glibc-2.42-uhc-decode-error.patch",
      "glibc-2.42-res-noaaaa-overlong.patch",
    ]
    for i, name in applyOrder:
      check UpstreamPatches[i].file.endsWith(name)
    for patch in UpstreamPatches:
      check fileSha256(recipeDir / patch.file) == patch.sha256
    let language = patchText("glibc-2.42-language-path.patch")
    check "f4fa8bf4cd845d837a44e11cbc1f301b3c390735" in language
    check "03067f3c5e39aec5ec250a44bc1b395a1afd45e8" in language
    check "GLIBC-SA-2026-0025" in language
    check "+\t  if (IS_PATH_WITH_DIR (single_locale)\n" &
      "+\t      || strcmp (single_locale, \"..\") == 0)\n" in language
    check "-\t  if (ENABLE_SECURE && IS_PATH_WITH_DIR (single_locale))" in
      language
    # The release tarball has no 2.42.1 NEWS section for upstream's note.
    check "diff --git a/NEWS" notin language
    let charset = patchText("glibc-2.42-output-charset-secure.patch")
    check "52413b8eddd0e14bd558a4e20a50639867972717" in charset
    check "8b25d5a7c2940f0058a5274006f9ca337824e455" in charset
    check "GLIBC-SA-2026-0033" in charset
    check "+  \"OUTPUT_CHARSET\\0\"" in charset
    check "+\t  const char *value = __libc_secure_getenv (\"OUTPUT_CHARSET\");" in
      charset
    check "-\t  const char *value = getenv (\"OUTPUT_CHARSET\");" in charset
    let uhc = patchText("glibc-2.42-uhc-decode-error.patch")
    check "35ddda351d47eefacbae47d2c42674694b0470ec" in uhc
    check "ceaaea8ac1c18c829db40be6cee4895d03d905b3" in uhc
    check "GLIBC-SA-2026-0029" in uhc
    # Upstream's credits stay with each vendored commit.
    check "Reported-by: Dickson Wu (SEAL & CertiK)" in uhc
    check "Signed-off-by: Avinal Kumar <avinal.xlvii@gmail.com>" in language
    check "Reviewed-by: Carlos O'Donell <carlos@redhat.com>" in charset
    check "diff --git a/iconvdata/Makefile " in uhc
    check "\n+$(objpfx)tst-bug35016.out: " in uhc
    let strfmon = patchText("glibc-2.42-strfmon-justification.patch")
    check "6ad255db1dad9f2761935d3125b5bc7fa0e6128f" in strfmon
    check "b090cf226ff65b913e41536f1f573f500855615c" in strfmon
    check "GLIBC-SA-2026-0017" in strfmon
    check "diff --git a/stdlib/tst-strfmon-bug34510.c " in strfmon
    let cp1255 = patchText("glibc-2.42-cp1255-mb-cur-max.patch")
    check "9e2dfdbdc76198af6aeb8d50ecb264f869694181" in cp1255
    check "622b721b2376ca512bcc4e671c26f1de9555d9a8" in cp1255
    check "GLIBC-SA-2026-0036" in cp1255
    check "+<mb_cur_max> 3" in cp1255
    let iso = patchText("glibc-2.42-iso-2022-cn-ext-so.patch")
    check "85a0a0562a51c7778918f77ae4bf82e3459eefc0" in iso
    check "170ee485fa89b95c3bb7d5606c9812c6c100c9be" in iso
    check "GLIBC-SA-2026-0030" in iso
    check "Signed-off-by: JT Wang <skyman-wftw@hotmail.com>" in iso
    let ibm = patchText("glibc-2.42-ibm1390-combining.patch")
    check "47559c920d1fb3b870589afb98a4b28c90b00765" in ibm
    check "77fe280828e85ac329e5644e8546440e9c1b0453" in ibm
    check "GLIBC-SA-2026-0031" in ibm
    check "diff --git a/iconvdata/tst-iconv-ibm1390.c " in ibm
    # Its iconvdata/Makefile hunks register the test.
    check "\n+$(objpfx)tst-iconv-ibm1390.out: " in ibm
    # Batch 1 of further release-branch fixes, in release-branch order.
    const batch1 = [
      ("glibc-2.42-memalign-alignment.patch", "GLIBC-SA-2026-0001",
       "b0ec8fb689df862171f0f78994a3bdeb51313545",
       "c9188d333717d3ceb7e3020011651f424f749f93"),
      ("glibc-2.42-scanf-mc-allocation.patch", "GLIBC-SA-2026-0009",
       "4ebd33dd77eabe8d4c45232bed4b42a31d2f9edc",
       "839898777226a3ed88c0859f25ffe712519b4ead"),
      ("glibc-2.42-tdelete-stack.patch", "GLIBC-SA-2026-0018",
       "2ea357280d82dab462851419a2338d940516a37e",
       "e2789c46e3bfdcd67a82bea9946b315c179e83d3"),
      ("glibc-2.42-fopen-ccs-empty.patch", "GLIBC-SA-2026-0015",
       "2ba6f4c063e9b2d451e25e758d704f33b5d958a6",
       "9765a538ebf8661a6e5578e01e35a3dd30db7eb4"),
      ("glibc-2.42-wscanf-terminator.patch", "GLIBC-SA-2026-0027",
       "f30ac9a9b85be387052f2eb3899fcda52f9f77a1",
       "3ccbe46830772e17c460a1d28a884a7c59b03d35"),
    ]
    for i, entry in batch1:
      let (name, advisory, release, master) = entry
      let patch = UpstreamPatches[idx(name)]
      check patch.file.endsWith(name)
      let text = readFile(recipeDir / patch.file)
      check advisory in text
      check release in text
      check master in text
      check "diff --git a/NEWS" notin text
    # The fopen fix carries its separate upstream test commit as well.
    check "552849c43c8f14b35af3c0496502748b9c549a2a" in
      patchText("glibc-2.42-fopen-ccs-empty.patch")
    let origin = patchText("glibc-2.42-origin-secure.patch")
    check "GLIBC-SA-2026-0022" in origin
    check "58927d6ca643e6c5b00625d7b5b323f7e14dc791" in origin
    check "ed0c137b97eb940b4b64981e84ed806d3276edd9" in origin
    check "diff --git a/elf/tst-origin-secure.c " in origin
    let nsPrint = patchText("glibc-2.42-ns-sprintrrf-unknown.patch")
    check "GLIBC-SA-2026-0011" in nsPrint
    for commit in ["f2f55eac9e6f1167486f2694dea88adf87c77fdd",
        "3c27e5170c456a69807348de8586c123f62a51f6",
        "509d819cea20f5d6c615eed1f869cc930effd9d2",
        "05dc6da0b4e12dbc60d3705e4961b823d3f7026d",
        "299e1d25c32c5f9ef78ddd6cbfd0c6a09a1f4227",
        "ca44a6609c29a683b03575fa035c6d17aa591e72"]:
      check commit in nsPrint
    check "diff --git a/include/resolv.h " in nsPrint
    # The recipe's grep checks use lines the prerequisites add; check here
    # that the fix's own section (the last of the ns_print.c diffs, from
    # 299e1d25) is present: it removes the per-type TSIG formatting.
    let fixSection = nsPrint.rfind("diff --git a/resolv/ns_print.c ")
    require fixSection > 0
    check nsPrint.count("diff --git a/resolv/ns_print.c ") == 4
    check "\n-\tcase ns_t_tsig: {\n" in nsPrint[fixSection .. ^1]
    # ...and the recipe checks that the line is gone after the patch.
    check ("resolv/ns_print.c", "case ns_t_tsig: {") in
      UpstreamPatches[idx("glibc-2.42-ns-sprintrrf-unknown.patch")].removedLines
    let rdata = patchText("glibc-2.42-ns-sprintrrf-rdata.patch")
    check "GLIBC-SA-2026-0012" in rdata
    for commit in ["cb4c62448047c043981deea84e5e01eccf8b36d4",
        "a7b60d23bbb56eaef59f4962e4140062e552600a",
        "296fb7f4a2b35db13efef52609f8efc00291b2a8",
        "4ba0b79b9596e5a4951cc9eaa1546a55e543e083"]:
      check commit in rdata
    check "diff --git a/resolv/tst-ns_sprintrr.c " in rdata
    check "diff --git a/resolv/Makefile " in rdata
    check "diff --git a/NEWS" notin rdata
    # Second batch, in apply order.
    const batch2 = [
      ("glibc-2.42-regexec-copy-regs.patch", "GLIBC-SA-2026-0034",
       "f972f705f27ec11547f163cdd6e10b5074cc463d",
       "99fe2488cf890734b900bc825183f80e59c62fa8"),
      ("glibc-2.42-shift-jisx0213-pending.patch", "GLIBC-SA-2026-0019",
       "67db60ee152d221782d2ae915268871d3e06a007",
       "68d94bbe50b7577d48998107d632ef3a0df050e3"),
      ("glibc-2.42-euc-jisx0213-pending.patch", "GLIBC-SA-2026-0020",
       "87c2795cf6a7584e351036ab43e74b03ccc54a83",
       "4dafa087ff5fe7df45bd37dc727e988da6b8c935"),
      ("glibc-2.42-resolv-search-truncation.patch", "GLIBC-SA-2026-0021",
       "c0c8a45dee30c8089822d859575a3ad4324b15ff",
       "506ea57086bfb9ce3daff1c14246a1cb532aba0a"),
      ("glibc-2.42-nscd-alloca.patch", "GLIBC-SA-2026-0016",
       "9ff7ecb4cd1c12c6b8b24653ecf44841fb866be5",
       "cbf59b836645b6ac69ad8c47a560598bc4942ecc"),
    ]
    for i, entry in batch2:
      let (name, advisory, release, master) = entry
      let patch = UpstreamPatches[idx(name)]
      check patch.file.endsWith(name)
      let text = readFile(recipeDir / patch.file)
      check advisory in text
      check release in text
      check master in text
      check "diff --git a/NEWS" notin text
    # Third batch, in apply order, each with its upstream test file;
    # then the test for GLIBC-SA-2026-0019/-0020 and the GLIBC-SA-2026-0037
    # fix, whose Makefile hunks need lines the third batch adds.
    const batch3 = [
      ("glibc-2.42-regex-allocation-failure.patch", "GLIBC-SA-2026-0028",
       "93816c09e29f356e0ad2871a487f0ae8e0582445",
       "2a605083deb2c26e93b3be9943f5139e932c9f96",
       "posix/tst-regcomp-bracket-free.c"),
      ("glibc-2.42-glob-allocation-failure.patch", "GLIBC-SA-2026-0032",
       "cf16a6933ca5cb55928fe39cd3d50530a7a7237f",
       "b21dfcc4121b9a1b46e6f3cdafa6994824ed6fb0",
       "posix/tst-glob-nospace.c"),
      ("glibc-2.42-wordexp-reuse.patch", "GLIBC-SA-2026-0003",
       "cbf39c26b25801e9bc88499b4fd361ac172d4125",
       "80cc58ea2de214f85b0a1d902a3b668ad2ecb302",
       "posix/tst-wordexp-reuse.c"),
      ("glibc-2.42-wordexp-tilde.patch", "GLIBC-SA-2026-0013",
       "7414631f8aec8b9cee1a8311506e1fdcd9b94c0d",
       "07c24f35392b727e6100d33edfdf811a6c68c218",
       "posix/tst-wordexp-tilde.c"),
      ("glibc-2.42-wordexp-append.patch", "GLIBC-SA-2026-0014",
       "8be3551ccb4e17e93ad82152de56d2c90de21f97",
       "e2cefe16c37a617df9f11407cb00a272a6098823",
       "posix/tst-wordexp-append.c"),
      ("glibc-2.42-ungetwc-wide-stream.patch", "GLIBC-SA-2026-0010",
       "b4bca35ab9e76890504c4dbdd5eaf15a93514580",
       "ef3bfb5f910011f3780cb06aa47e730035f53285",
       "libio/bug-wgenops-bz33998.c"),
      ("glibc-2.42-getnetbyaddr-default-network.patch", "GLIBC-SA-2026-0002",
       "453e6b8dbab935257eb0802b0c97bca6b67ba30e",
       "e56ff82d5034ec66c6a78f517af6faa427f65b0b",
       "resolv/tst-resolv-network.c"),
      ("glibc-2.42-dns-ptr-record-count.patch", "GLIBC-SA-2026-0005",
       "8e863fb1c92360520704a69dc948be6bb4a17cb3",
       "9f5f18aab40ec6b61fa49a007615e6077e9a979b",
       "resolv/tst-resolv-dns-section.c"),
      ("glibc-2.42-dns-ptr-hostname-check.patch", "GLIBC-SA-2026-0006",
       "426378547e6ddead92f28f5558a124eb0821d2f9",
       "e10977481f4db4b2a3ce34fa4c3a1e26651ae312",
       "resolv/tst-resolv-invalid-ptr.c"),
      ("glibc-2.42-ibm1390-pending.patch", "GLIBC-SA-2026-0007",
       "f13c1bb0f97fbc12a6ba1ab5669ce561ea32b80a",
       "d6f08d1cf027f4eb2ba289a6cc66853722d4badc",
       "iconvdata/tst-bug33980.c"),
      ("glibc-2.42-jisx0213-progress-test.patch", "GLIBC-SA-2026-0020",
       "0afd4d5feb591512629d5f46ceab310b54a06034",
       "35efcffa97553df071bc37ab31fd7dc2c634e7da",
       "iconvdata/tst-jisx0213-progress.c"),
      ("glibc-2.42-res-noaaaa-overlong.patch", "GLIBC-SA-2026-0037",
       "22bacba48f19ed4d61bf840429f0b304429a2c0c",
       "6aa93817a5ed753f1cf00a082b68cab455786452",
       "resolv/tst-resolv-noaaaa-truncated.c"),
    ]
    for i, entry in batch3:
      let (name, advisory, release, master, testFile) = entry
      let patch = UpstreamPatches[idx(name)]
      check patch.file.endsWith(name)
      let text = readFile(recipeDir / patch.file)
      check advisory in text
      check release in text
      check master in text
      check ("diff --git a/" & testFile & " ") in text
      check "diff --git a/NEWS" notin text
    # The two tests left unregistered in the second batch are registered now.
    let jisTest = patchText("glibc-2.42-jisx0213-progress-test.patch")
    check "+\ttst-jisx0213-progress\n" in jisTest
    check "+$(objpfx)tst-jisx0213-progress.out: \\\n" in jisTest
    let noaaaa = patchText("glibc-2.42-res-noaaaa-overlong.patch")
    check "+  tst-resolv-noaaaa-truncated \\\n" in noaaaa
    check "+$(objpfx)tst-resolv-noaaaa-truncated: $(objpfx)libresolv.so \\\n" in
      noaaaa
    check "Upstream adds no test" notin
      patchText("glibc-2.42-shift-jisx0213-pending.patch")
    check "Upstream adds no test" notin
      patchText("glibc-2.42-ns-sprintrrf-unknown.patch")
    for text in [strfmon, cp1255, iso, ibm, origin, nsPrint]:
      check "diff --git a/NEWS" notin text
    check "+\t\tinptr = oldinptr;" in uhc
    check "diff --git a/iconvdata/tst-bug35016.c " in uhc
    # Release-branch NEWS context is not in the 2.42 tarball.
    check "diff --git a/NEWS" notin uhc
    # Every post-check line is one the patch adds (or, for removedLines,
    # one it removes).
    for patch in UpstreamPatches:
      let text = readFile(recipeDir / patch.file)
      for (file, line) in patch.addedLines:
        check ("diff --git a/" & file & " ") in text
        var added = false
        for patchLine in text.splitLines():
          if patchLine.startsWith("+") and line in patchLine:
            added = true
        check added
      for (file, line) in patch.removedLines:
        check ("diff --git a/" & file & " ") in text
        var removed = false
        for patchLine in text.splitLines():
          if patchLine.startsWith("-") and line in patchLine:
            removed = true
        check removed
      for (file, line, _) in patch.countedLines:
        check ("diff --git a/" & file & " ") in text
        var changed = false
        for patchLine in text.splitLines():
          if (patchLine.startsWith("+") or patchLine.startsWith("-")) and
              line in patchLine:
            changed = true
        check changed

  when defined(reproProviderMode):
    proc patchPrefix(): string =
      ## The emitted configure script up to (not including) the ldconfig
      ## transformation: `set -e;` plus the upstream patch commands.
      let script = emittedActions().configureAction().configureScript()
      let stop = script.find("python3 ./patches/enable-dynamic-ldconfig.py")
      doAssert stop > 0, script
      result = script[0 ..< stop]
      doAssert result.startsWith("set -e; "), result

    proc writePreImage(srcRoot: string) =
      ## Rebuild, from the patches' own hunks, the text of every file they
      ## modify: context plus removed lines, hunk after hunk, patch after
      ## patch, each hunk's text marked off as its own region. git applies a
      ## hunk with less leading context than usual only at the start of a
      ## file, and one with less trailing context than leading only at its
      ## end, so those regions go first and last.
      var names: seq[string]
      var bodies, tails: seq[string]
      var current = -1
      var hunk = ""
      var inHunk, atStart, sawChange = false
      var leading, trailing = 0
      template flushHunk() =
        if inHunk:
          if atStart:
            bodies[current].add(hunk)
          elif trailing < leading:
            tails[current].add("/* fixture region */\n" & hunk)
          else:
            bodies[current].add("/* fixture region */\n" & hunk)
        inHunk = false
      for patch in UpstreamPatches:
        for line in readFile(recipeDir / patch.file).splitLines():
          if line.startsWith("diff --git"):
            flushHunk()
          elif line.startsWith("--- a/"):
            flushHunk()
            let name = line[6 .. ^1]
            current = names.find(name)
            if current < 0:
              names.add(name)
              bodies.add("")
              tails.add("")
              current = names.high
          elif line.startsWith("--- /dev/null"):
            flushHunk()
            current = -1
          elif line.startsWith("@@"):
            flushHunk()
            if current >= 0:
              inHunk = true
              atStart = line.startsWith("@@ -1,")
              hunk = ""
              leading = 0
              trailing = 0
              sawChange = false
          elif inHunk and (line.len == 0 or line[0] in {' ', '-', '+'}):
            if line.len == 0 or line[0] == ' ':
              if sawChange: inc trailing
              else: inc leading
              hunk.add((if line.len == 0: "" else: line[1 .. ^1]) & "\n")
            else:
              sawChange = true
              trailing = 0
              if line[0] == '-':
                hunk.add(line[1 .. ^1] & "\n")
        flushHunk()
      # A count check also counts copies of its line outside the patches'
      # hunks (glibc has them; the fixture does not). Add such copies, each
      # in its own region, so the patched fixture has the checked counts.
      for patch in UpstreamPatches:
        for (file, line, count) in patch.countedLines:
          var seen = 0
          for other in UpstreamPatches:
            var current = ""
            for patchLine in readFile(recipeDir / other.file).splitLines():
              if patchLine.startsWith("--- a/"):
                current = patchLine[6 .. ^1]
              elif patchLine.startsWith("--- "):
                current = ""
              elif patchLine.startsWith("+++ "):
                discard
              elif current == file and patchLine.len > 0 and
                  patchLine[0] in {' ', '+'} and line in patchLine:
                inc seen
          let i = names.find(file)
          doAssert i >= 0 and seen <= count, file & ": " & line
          for _ in seen ..< count:
            bodies[i].add("/* fixture region */\n" & line & "\n")
      for i, name in names:
        createDir(parentDir(srcRoot / name))
        writeFile(srcRoot / name, bodies[i] & tails[i])

    proc makeRecipeRoot(root: string; tamper = false) =
      createDir(root / "patches")
      for patch in UpstreamPatches:
        var text = readFile(recipeDir / patch.file)
        if tamper:
          text = text.replace("single_locale, \"..\"", "single_locale, \".\"")
        writeFile(root / patch.file, text)
      writePreImage(root / "src")

    proc runPrefix(root, prefix: string; env = ""): (string, int) =
      ## Mirror the constructor's `set -e; <patches>; <next command>`.
      let marker = root / "next-command-ran"
      result = execCmdEx("cd " & quoteShell(root) & " && " & env & "sh -c " &
        quoteShell(prefix & ": > " & quoteShell(marker)))

    proc fullyPatched(root: string): bool =
      for patch in UpstreamPatches:
        for (file, line) in patch.addedLines:
          if line notin readFile(root / "src" / file):
            return false
        for (file, line) in patch.removedLines:
          if line in readFile(root / "src" / file):
            return false
        for (file, line, count) in patch.countedLines:
          if readFile(root / "src" / file).count(line) != count:
            return false
      fileExists(root / "src" / "intl" / "tst-gettext-path-traversal.c") and
        fileExists(root / "src" / "intl" /
          "tst-gettext-output-charset-secure.c") and
        fileExists(root / "src" / "iconvdata" / "tst-bug35016.c") and
        fileExists(root / "src" / "stdlib" / "tst-strfmon-bug34510.c") and
        fileExists(root / "src" / "iconvdata" / "tst-iconv-ibm1390.c") and
        fileExists(root / "src" / "stdio-common" / "tst-vfscanf-bz34008.c") and
        fileExists(root / "src" / "libio" / "tst-fopen-ccs-empty.c") and
        fileExists(root / "src" / "stdio-common" / "tst-wscanf-nul.c") and
        fileExists(root / "src" / "elf" / "tst-origin-secure.c") and
        fileExists(root / "src" / "resolv" / "tst-ns_sprintrr.c") and
        fileExists(root / "src" / "posix" / "tst-regexec-regs-free.c") and
        fileExists(root / "src" / "resolv" / "tst-resolv-noaaaa-truncated.c") and
        fileExists(root / "src" / "iconvdata" / "tst-jisx0213-progress.c") and
        fileExists(root / "src" / "posix" / "tst-glob-nospace.c") and
        fileExists(root / "src" / "posix" / "tst-wordexp-reuse.c") and
        fileExists(root / "src" / "posix" / "tst-wordexp-tilde.c") and
        fileExists(root / "src" / "posix" / "tst-wordexp-append.c") and
        fileExists(root / "src" / "libio" / "bug-wgenops-bz33998.c") and
        fileExists(root / "src" / "resolv" / "tst-resolv-dns-section.c") and
        fileExists(root / "src" / "resolv" / "tst-resolv-invalid-ptr.c") and
        fileExists(root / "src" / "iconvdata" / "tst-bug33980.c")

    proc gitInit(dir: string) =
      createDir(dir)
      let (output, code) = execCmdEx("env -u GIT_DIR -u GIT_WORK_TREE " &
        "git init -q " & quoteShell(dir))
      doAssert code == 0, output

    test "emitted patch commands apply the fixes and stop on any failure":
      let prefix = patchPrefix()
      for patch in UpstreamPatches:
        check patch.sha256 in prefix
        check ("git -C ./src apply -p1 --whitespace=nowarn \"$PWD\"/" &
          patch.file & "; ") in prefix
        for (file, _) in patch.addedLines:
          check (" ./src/" & file & "; ") in prefix
      check ("test \"$(grep -cF -- 'case ns_t_tsig: {' " &
        "./src/resolv/ns_print.c)\" = 0; ") in prefix
      check ("test \"$(grep -cF -- 'if (new_array_start != NULL)' " &
        "./src/posix/regcomp.c)\" = 2; ") in prefix
      check ("test \"$(grep -cF -- 're_free (mctx->bkref_ents);' " &
        "./src/posix/regexec.c)\" = 1; ") in prefix
      check "env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE " in prefix
      # Each patch command is `;`-terminated, never `&&`-joined, so
      # `set -e` stops the script at the first failing one.
      check " && git " notin prefix
      check " && grep " notin prefix
      check " && env " notin prefix

      let scratch = createTempDir("repro-glibc-patches-", "")
      defer: removeDir(scratch)

      # Green: the pre-image tree gets both fixes and the script continues.
      let good = scratch / "good"
      makeRecipeRoot(good)
      var (output, code) = runPrefix(good, prefix)
      check code == 0
      check fileExists(good / "next-command-ran")
      check fullyPatched(good)
      let patched = readFile(good / "src" / "intl" / "dcigettext.c")
      check "if (ENABLE_SECURE && IS_PATH_WITH_DIR" notin patched

      # An already-patched tree does not take the patches again: stop.
      removeFile(good / "next-command-ran")
      (output, code) = runPrefix(good, prefix)
      check code != 0
      check "patch does not apply" in output or "already exists" in output
      check not fileExists(good / "next-command-ran")

      # A vendored patch that no longer matches its recorded hash: stop.
      let tampered = scratch / "tampered"
      makeRecipeRoot(tampered, tamper = true)
      (output, code) = runPrefix(tampered, prefix)
      check code != 0
      check "FAILED" in output
      check not fileExists(tampered / "next-command-ran")
      check not fullyPatched(tampered)

    test "patch commands never continue on unpatched source":
      let prefix = patchPrefix()
      let scratch = createTempDir("repro-glibc-patches-", "")
      defer: removeDir(scratch)

      # A recipe inside a git checkout, under a directory whose name holds
      # ':'. git cannot take that path as a discovery ceiling, finds the
      # enclosing repository and skips the hunks with status 0; the
      # added-line checks must stop the script.
      let outer = scratch / "outer"
      gitInit(outer)
      let colon = outer / "with:colon"
      makeRecipeRoot(colon)
      var (output, code) = runPrefix(colon, prefix)
      check (code != 0 and not fileExists(colon / "next-command-ran")) or
        (code == 0 and fullyPatched(colon))
      check not (code == 0 and not fullyPatched(colon))

      # Inherited GIT_DIR / GIT_WORK_TREE naming an enclosing repository
      # would make git skip the hunks the same way. The commands drop
      # them, so the fixes apply.
      let repo = scratch / "repo"
      gitInit(repo)
      let nested = repo / "recipe"
      makeRecipeRoot(nested)
      (output, code) = runPrefix(nested, prefix,
        env = "GIT_DIR=" & quoteShell(repo / ".git") & " GIT_WORK_TREE=" &
          quoteShell(repo) & " GIT_INDEX_FILE=" &
          quoteShell(repo / ".git" / "index") & " ")
      check code == 0
      check fileExists(nested / "next-command-ran")
      check fullyPatched(nested)

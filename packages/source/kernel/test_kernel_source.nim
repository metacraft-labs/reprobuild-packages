## Metadata regression checks for the source-built Linux kernel.
## Covers native build tools, the pinned upstream fetch, artifact kinds,
## and version metadata without compiling or booting the kernel.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

# Side-effect import: triggers the package macro which registers
# fetch spec + make flags + executable + files artifacts under
# ``kernelSource`` at module init time.
import ./repro

const ExpectedUrl =
  "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.6.142.tar.xz"

const ExpectedHash =
  "b2f6607a75cd27b2e368cf2d25e1637e1e0da9dfed4cda536658879eee6f2b70"

suite "kernelSource — from-source recipe smoke test":

  test "kbuild tools are explicit build-platform requirements":
    let packages = registeredPackages().filterIt(it.packageName == "kernelSource")
    check packages.len == 1
    if packages.len == 1:
      let pkg = packages[0]
      for name in ["binutils", "sed", "awk", "grep", "find", "bc", "cmp", "gzip"]:
        let uses = pkg.nativeBuildDeps.filterIt(it.packageSelector == name)
        check uses.len == 1
        if uses.len == 1:
          check uses[0].depKind == DepKindNative
      check pkg.toolUses.filterIt(it.packageSelector == "bc").len == 0

  test "fetch spec carries the upstream URL verbatim":
    # M9.H registry round-trip — URL is recorded exactly as declared.
    let spec = registeredFetchSpec("kernelSource")
    check spec.packageName == "kernelSource"
    check spec.url == ExpectedUrl

  test "fetch spec hash is a 64-char sha256 hex string":
    # sha256 over the vendored 140,641,384-byte tarball; length check
    # guards against a future bump that forgets to widen the hash
    # alongside the URL.
    let spec = registeredFetchSpec("kernelSource")
    check spec.hashHex.len == 64
    check spec.hashHex == ExpectedHash
    check spec.hashAlg == dshaSha256

  test "fetch spec is the tarball variant with extractStrip = 1":
    # Tarball vs git-archive discriminant + the canonical
    # ``--strip-components=1`` convention upstream uses for
    # cdn.kernel.org tarballs (the top-level dir inside is
    # ``linux-<version>/`` which we strip).
    let spec = registeredFetchSpec("kernelSource")
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "artifacts register the bzImage as dakExecutable":
    # M3 artifact registry: bzImage must be tagged
    # ``dakExecutable`` because it is the BOOTABLE kernel image.
    # A regression that mis-tagged it as ``dakFiles`` would route
    # the binary under ``share/`` instead of ``bin/`` / ``boot/``,
    # breaking the activation layer's bootloader-menu generator.
    let arts = registeredArtifacts("kernelSource")
    check arts.len == 4
    var seenBzImage = false
    for art in arts:
      check art.packageName == "kernelSource"
      if art.artifactName == "bzImage":
        check art.kind == dakExecutable
        seenBzImage = true
    check seenBzImage

  test "artifacts register vmlinux / systemMap / kernelRelease as dakFiles":
    # M3 artifact registry: the three non-bootable outputs must all
    # be tagged ``dakFiles``. A regression that flattened the
    # discriminator (e.g. labelling them all as executable) would
    # mis-route them on install.
    let arts = registeredArtifacts("kernelSource")
    var seenVmlinux = false
    var seenSystemMap = false
    var seenKernelRelease = false
    for art in arts:
      case art.artifactName
      of "vmlinux":
        check art.kind == dakFiles
        seenVmlinux = true
      of "systemMap":
        check art.kind == dakFiles
        seenSystemMap = true
      of "kernelRelease":
        check art.kind == dakFiles
        seenKernelRelease = true
      else: discard
    check seenVmlinux
    check seenSystemMap
    check seenKernelRelease

  test "versions block records the upstream tag + URL + repository":
    # M2 versions registry: the upstream cdn.kernel.org tag is
    # recorded for ``repro update-source`` even though the live
    # fetch points at the vendored copy. The repository points at
    # the canonical Linus tree on git.kernel.org.
    let vs = registeredVersions("kernelSource")
    check vs.len == 1
    check vs[0].version == "6.6.142"
    check vs[0].sourceRevision == "v6.6.142"
    check vs[0].sourceUrl ==
      "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.6.142.tar.xz"
    check vs[0].sourceRepository ==
      "https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git"

# The ``scripts/config`` argument vector the build rendered before the
# Android container fragment existed, rebuilt here from the recipe's own
# lists. The default rendering must equal it byte for byte.
proc renderWithoutFragment(configScript, configFile: string): string =
  var parts = @[configScript, "--file", configFile]
  for symbol in KernelConfigDisabled:
    parts.add("--disable")
    parts.add(symbol)
  for symbol in KernelConfigEnabled:
    parts.add("--enable")
    parts.add(symbol)
  for (symbol, value) in KernelConfigStrings:
    parts.add("--set-str")
    parts.add(symbol)
    parts.add("'" & value & "'")
  parts.join(" ")

proc patchCommands(): seq[string] =
  ## Every shell command line the registered build actions carry.
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.encodedValue.len > 0:
        for value in arg.encodedValue.split('\x1f'):
          result.add(value)

suite "kernelSource — Android container fragment, off by default":

  const script = "./src/scripts/config"
  const file = "./src/.config"

  test "the configurable is registered and defaults to off":
    check KernelAndroidContainerConfigKey in registeredConfigKeys()
    check readConfigurable[bool](KernelAndroidContainerConfigKey) == false
    check not androidContainerRequested()

  test "the default rendering is byte-identical to the one without the fragment":
    let before = renderWithoutFragment(script, file)
    check kernelConfigCommand(script, file) == before
    check kernelConfigCommand(script, file, androidContainer = false) == before

  test "the default rendering names no symbol the fragment adds":
    let rendered = kernelConfigCommand(script, file)
    for symbol in KernelAndroidContainerEnabled:
      if symbol in KernelConfigEnabled:
        continue
      check not (rendered.contains(" " & symbol & " ") or
                 rendered.endsWith(" " & symbol))

  test "the Android rendering appends the fragment after the default one":
    let default = kernelConfigCommand(script, file)
    let android = kernelConfigCommand(script, file, androidContainer = true)
    check android.startsWith(default & " ")
    var tail: seq[string]
    for symbol in KernelAndroidContainerEnabled:
      tail.add("--enable")
      tail.add(symbol)
    for (symbol, value) in KernelAndroidContainerStrings:
      tail.add("--set-str")
      tail.add(symbol)
      tail.add("'" & value & "'")
    check android == default & " " & tail.join(" ")

  test "the fragment asks for every symbol =y and sets only its strings":
    # ``scripts/config --enable`` writes ``=y``. A ``--module`` or
    # ``--disable`` in the fragment would ask for a module the attested
    # boot cannot load, or remove something the default kernel has.
    let default = kernelConfigCommand(script, file)
    let android = kernelConfigCommand(script, file, androidContainer = true)
    let added = android[default.len .. ^1]
    check not added.contains("--module")
    check not added.contains("--disable")
    check added.count("--enable ") == KernelAndroidContainerEnabled.len
    check added.count("--set-") == KernelAndroidContainerStrings.len
    check added.count("--set-str ") == KernelAndroidContainerStrings.len

  test "no global binder device: binderfs is the only source of them":
    check ("ANDROID_BINDER_DEVICES", "") in KernelAndroidContainerStrings
    check kernelConfigCommand(script, file, androidContainer = true).endsWith(
      " --set-str ANDROID_BINDER_DEVICES ''")

  test "the fragment does not contradict the default lists":
    for symbol in KernelAndroidContainerEnabled:
      check symbol notin KernelConfigDisabled
      check symbol notin KernelAndroidContainerBaseline
      for (name, _) in KernelConfigStrings:
        check symbol != name
    for (name, _) in KernelAndroidContainerStrings:
      check name notin KernelConfigDisabled
      for (other, _) in KernelConfigStrings:
        check name != other

  test "the fragment lists are well formed":
    for list in [KernelAndroidContainerEnabled, KernelAndroidContainerBaseline,
                 KernelAndroidContainerSelected, KernelAndroidContainerSymbols]:
      check list.deduplicate().len == list.len
      for symbol in list:
        check symbol.len > 0
        check not symbol.startsWith("CONFIG_")
        for c in symbol:
          check c in {'A' .. 'Z', '0' .. '9', '_'}
    # Every requested symbol is checked in the resolved configuration.
    for symbol in KernelAndroidContainerEnabled:
      check symbol in KernelAndroidContainerSymbols

  test "the fragment covers what an Android container needs":
    # Spelled out here rather than read from the recipe, so that removing
    # a symbol from the recipe cannot quietly remove it from this check.
    for symbol in ["ANDROID_BINDER_IPC", "ANDROID_BINDERFS", "PSI",
                   "DMABUF_HEAPS", "DMABUF_HEAPS_SYSTEM", "SYNC_FILE",
                   "UHID", "FUSE_FS", "TUN", "BRIDGE", "VETH",
                   "IP_NF_NAT", "IP_NF_TARGET_MASQUERADE",
                   "NETFILTER_XT_TARGET_MASQUERADE", "IP_NF_MANGLE",
                   "NETFILTER_XT_TARGET_CHECKSUM", "IP6_NF_NAT",
                   "IP6_NF_TARGET_MASQUERADE", "NF_TABLES", "NFT_NAT",
                   "NFT_MASQ", "NFT_COMPAT", "NET_ACT_MIRRED", "IFB",
                   "MEMCG", "CGROUP_BPF", "BPF_SYSCALL", "USER_NS"]:
      check symbol in KernelAndroidContainerEnabled

  test "the registered build renders the default configuration":
    # The build block reads the configurable at registration time; with
    # the default it must carry the default rendering and none of the
    # fragment.
    let expected = kernelConfigCommand(script, file)
    let android = kernelConfigCommand(script, file, androidContainer = true)
    let commands = patchCommands()
    var found = false
    for command in commands:
      if command.contains(expected):
        found = true
      check not command.contains(android)
    check found

  test "overriding the configurable turns the fragment on":
    setConfigurable[bool](KernelAndroidContainerConfigKey, true)
    try:
      check androidContainerRequested()
      check kernelConfigCommand(script, file, androidContainerRequested()) ==
        kernelConfigCommand(script, file, androidContainer = true)
    finally:
      resetConfigurable(KernelAndroidContainerConfigKey)
    check not androidContainerRequested()

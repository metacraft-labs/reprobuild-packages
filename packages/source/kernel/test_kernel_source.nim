## Metadata regression checks for the source-built Linux kernel.
## Covers native build tools, the pinned upstream fetch, artifact kinds,
## and version metadata without compiling or booting the kernel.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import repro_dsl_stdlib/configurables  # `.value` of the configurable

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

suite "kernelSource — Android container fragment, off by default":
  # Unit checks on the request alone; whether ``olddefconfig`` keeps every
  # symbol built in is the opt-in
  # ``test_kernel_android_container_olddefconfig.nim``.

  const script = "./src/scripts/config"
  const file = "./src/.config"

  test "the configurable defaults to off":
    check not kernelAndroidContainer.value

  test "off renders exactly the request the default kernel always had":
    # The default kernel stays byte-identical: the renderer with the
    # fragment off is the renderer with no fragment argument at all, and
    # it requests none of the fragment's symbols.
    let stock = kernelConfigCommand(script, file)
    check kernelConfigCommand(script, file, androidContainer = false) == stock
    let words = stock.splitWhitespace()
    for symbol in KernelConfigAndroidContainer:
      if symbol in KernelConfigEnabled:
        continue
      check symbol notin words

  test "on appends the fragment and changes nothing before it":
    let stock = kernelConfigCommand(script, file)
    let android = kernelConfigCommand(script, file, androidContainer = true)
    var suffix = ""
    for symbol in KernelConfigAndroidContainer:
      suffix.add(" --enable " & symbol)
    check android == stock & suffix

  test "the fragment is a separate list":
    # Separate from the image kernel's lists, so switching it off can never
    # take away a symbol the default kernel asks for, and with no entry
    # repeated.
    for symbol in KernelConfigAndroidContainer:
      check symbol notin KernelConfigEnabled
      check symbol notin KernelConfigDisabled
      check KernelConfigAndroidContainer.count(symbol) == 1
      check symbol in KernelAndroidContainerSymbols
      check symbol == symbol.toUpperAscii()
      check not symbol.startsWith("CONFIG_")

  test "the fragment carries what an Android container needs":
    # Spelled out HERE rather than read from the recipe, so removing a
    # symbol from the recipe cannot quietly remove it from this check.
    for symbol in [
        "ANDROID_BINDER_IPC", "ANDROID_BINDERFS",       # binder, binderfs
        "PSI",                                          # pressure stalls
        "DMABUF_HEAPS", "DMABUF_HEAPS_SYSTEM",          # DMA-BUF heaps
        "SYNC_FILE", "UHID", "FUSE_FS",
        "TUN", "BRIDGE", "VETH",
        "NF_NAT", "IP_NF_NAT",                          # netfilter NAT
        "IP_NF_TARGET_MASQUERADE",                      # MASQUERADE
        "NETFILTER_XT_TARGET_CHECKSUM"]:                # CHECKSUM
      check symbol in KernelConfigAndroidContainer
    # Built in, as resolved, together with what Kconfig selects for them.
    for selected in ["NETFILTER_XT_NAT", "NETFILTER_XT_TARGET_MASQUERADE",
                     "NF_NAT_MASQUERADE"]:
      check selected in KernelAndroidContainerSymbols

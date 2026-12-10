## Opt-in gate: with the ``androidContainer`` configurable on, the kernel
## configuration the build ACTUALLY ENDS UP WITH carries every symbol of
## the Android container fragment built in (``=y``).
##
## ## Opt in
##
## The gate runs a real ``make defconfig`` + ``scripts/config`` +
## ``make olddefconfig`` against a real Linux tree, so it is off unless
## ``REPRO_KERNEL_ANDROID_GATE=1`` is set; otherwise its one test reports
## a skip that names the remedy. It never downloads a kernel. It reads the
## tree from, in order:
##
##   1. ``$REPRO_KERNEL_SRC``
##   2. the recipe's own extracted tree, ``packages/source/kernel/src``
##   3. ``$XDG_CACHE_HOME/reprobuild-packages/kernel-src/linux-<version>``,
##      the sha256-verified tree ``test_kernel_config_has_attestation_knobs``
##      extracts
##
## and refuses a tree whose ``Makefile`` is not the pinned version.
##
## ## Why "resolved" and not "requested"
##
## ``olddefconfig`` drops a requested symbol whose dependencies are unmet
## and rewrites a requested ``=y`` tristate to ``=m`` when a dependency is
## modular, and it does both without a word. The attested boot loads no
## module, so a symbol that resolves to ``=m`` is as missing as one that
## was dropped. The gate therefore fails on any fragment symbol that is
## absent, ``n`` or ``m`` in the resolved ``.config``, and names which.
##
## ## Mocking
##
## None: real kernel source, real ``make``, real ``scripts/config``, real
## ``olddefconfig``, and the argument vector rendered by the recipe's own
## ``kernelConfigCommand``.

import std/[exitprocs, os, osproc, strutils, tables, unittest]

import repro_project_dsl

# Side-effect import: registers the versions this gate reads, and brings in
# the configuration constants and renderer the build uses.
import ./repro

const
  PackageName = "kernelSource"
  RecipeDir = currentSourcePath().parentDir()
  GateEnv = "REPRO_KERNEL_ANDROID_GATE"
  KernelSrcEnv = "REPRO_KERNEL_SRC"

proc run(cmd: string): tuple[output: string, code: int] =
  let r = execCmdEx(cmd)
  (output: r.output, code: r.exitCode)

proc shellQuote(s: string): string =
  "'" & s.replace("'", "'\\''") & "'"

proc pinnedVersion(): string =
  let vs = registeredVersions(PackageName)
  doAssert vs.len == 1, "kernelSource must declare exactly one version"
  vs[0].version

proc looksLikeKernelTree(dir: string): bool =
  dir.len > 0 and fileExists(dir / "Makefile") and
    dirExists(dir / "scripts" / "kconfig") and
    fileExists(dir / "scripts" / "config")

proc treeVersion(dir: string): string =
  ## ``VERSION.PATCHLEVEL.SUBLEVEL`` from the top-level ``Makefile``.
  var fields = initTable[string, string]()
  for line in lines(dir / "Makefile"):
    for key in ["VERSION", "PATCHLEVEL", "SUBLEVEL"]:
      if line.startsWith(key & " ="):
        fields[key] = line.split('=', 1)[1].strip()
    if fields.len == 3:
      break
  fields.getOrDefault("VERSION") & "." & fields.getOrDefault("PATCHLEVEL") &
    "." & fields.getOrDefault("SUBLEVEL")

proc kernelSourceDir(version: string): string =
  var candidates: seq[string]
  let fromEnv = getEnv(KernelSrcEnv)
  if fromEnv.len > 0:
    doAssert looksLikeKernelTree(fromEnv),
      KernelSrcEnv & "=" & fromEnv & " is not a Linux source tree"
    candidates.add(fromEnv)
  candidates.add(RecipeDir / "src")
  let xdg = getEnv("XDG_CACHE_HOME")
  let cache = if xdg.len > 0: xdg else: getHomeDir() / ".cache"
  candidates.add(cache / "reprobuild-packages" / "kernel-src" /
                 ("linux-" & version))
  for dir in candidates:
    if looksLikeKernelTree(dir):
      let found = treeVersion(dir)
      doAssert found == version,
        dir & " is Linux " & found & ", but the recipe pins " & version
      return dir
  doAssert false,
    "no Linux " & version & " source tree found. Remedy: set " &
    KernelSrcEnv & "=<path to an extracted linux-" & version & " tree>, " &
    "or run test_kernel_config_has_attestation_knobs once to fetch and " &
    "verify the pinned tarball into the cache."

proc parseConfig(path: string): Table[string, string] =
  ## ``CONFIG_X=y`` -> ``"y"``; ``# CONFIG_X is not set`` -> ``"n"``.
  ## A symbol absent from the file is absent from the table: the state
  ## ``olddefconfig`` leaves behind when it drops a request.
  result = initTable[string, string]()
  for rawLine in lines(path):
    let line = rawLine.strip()
    if line.startsWith("CONFIG_"):
      let eq = line.find('=')
      if eq > 0:
        result[line[7 ..< eq]] = line[eq + 1 .. ^1]
    elif line.startsWith("# CONFIG_") and line.endsWith(" is not set"):
      result[line[9 ..< line.len - len(" is not set")]] = "n"

proc fragmentFailures(cfg: Table[string, string]): seq[string] =
  ## One line per fragment symbol that is not built in, saying whether it
  ## was dropped or demoted.
  for symbol in KernelAndroidContainerSymbols:
    let value = cfg.getOrDefault(symbol, "")
    if value == "y":
      continue
    case value
    of "":
      result.add(symbol & " DROPPED (absent from the resolved config)")
    of "m":
      result.add(symbol & "=m DEMOTED to a module the attested boot cannot load")
    else:
      result.add(symbol & "=" & value & " not built in")

type Resolution = object
  requested, resolved: Table[string, string]

proc resolve(srcDir, workDir, configCommand: string): Resolution =
  ## ``defconfig``, then ``configCommand`` (a ``scripts/config`` line whose
  ## ``--file`` is ``workDir/.config``), then ``olddefconfig``.
  removeDir(workDir)
  createDir(workDir)
  let kbuild = "make -s -C " & shellQuote(srcDir) & " O=" &
    shellQuote(workDir) & " ARCH=x86_64 "
  let defconfig = run(kbuild & "defconfig")
  doAssert defconfig.code == 0, "make defconfig failed:\n" & defconfig.output
  let applied = run(configCommand)
  doAssert applied.code == 0, "scripts/config failed:\n" & applied.output
  result.requested = parseConfig(workDir / ".config")
  let old = run(kbuild & "olddefconfig")
  doAssert old.code == 0, "make olddefconfig failed:\n" & old.output
  result.resolved = parseConfig(workDir / ".config")

if getEnv(GateEnv) != "1":
  suite "kernel configuration with the Android container fragment":
    test "every fragment symbol is y in the RESOLVED configuration":
      echo "[skip] opt-in: set " & GateEnv & "=1 (and " & KernelSrcEnv &
        "=<linux-" & pinnedVersion() & " tree> unless the attestation " &
        "gate has cached one) to resolve the configuration with olddefconfig"
      skip()
else:
  let version = pinnedVersion()
  let srcDir = kernelSourceDir(version)
  let configScript = srcDir / "scripts" / "config"
  let workRoot = getTempDir() / "repro-kernel-android-gate-" &
    $getCurrentProcessId()
  # Remove the scratch trees even when a check fails or the run quits early.
  addExitProc(proc() = removeDir(workRoot))
  echo "[info] kernel source: ", srcDir, " (", version, ")"
  echo "[info] resolving configurations under: ", workRoot

  proc resolveWith(name: string; androidContainer: bool;
                   extra = ""): Resolution =
    let dir = workRoot / name
    var command = kernelConfigCommand(configScript, dir / ".config",
                                      androidContainer)
    if extra.len > 0:
      command.add(" " & extra)
    resolve(srcDir, dir, command)

  let android = resolveWith("android", androidContainer = true)
  let default = resolveWith("default", androidContainer = false)

  suite "kernel configuration with the Android container fragment":

    test "every fragment symbol is y in the RESOLVED configuration":
      let failures = fragmentFailures(android.resolved)
      for f in failures:
        echo "[diag] ", f
      check failures.len == 0

    test "the verdict was taken from the resolved config":
      # ``STP`` and ``LLC`` are never requested: ``BRIDGE`` selects them.
      # ``NETFILTER_XT_NAT`` is ``m`` in the requested file (``defconfig``
      # makes ``IP_NF_NAT`` a module) and ``y`` only once ``IP_NF_NAT=y``
      # is resolved. A gate that read the requested file fails here.
      for selected in ["STP", "LLC"]:
        check selected in KernelAndroidContainerSelected
        check selected notin KernelAndroidContainerEnabled
        check not android.requested.hasKey(selected)
        check android.resolved.getOrDefault(selected, "") == "y"
      check android.requested.getOrDefault("NETFILTER_XT_NAT", "") == "m"
      check android.resolved.getOrDefault("NETFILTER_XT_NAT", "") == "y"

    test "the default configuration has none of the fragment's additions":
      # The configurable is off by default. ``ANDROID_BINDER_IPC`` and
      # ``UHID`` are not in ``defconfig``; ``IP_NF_TARGET_MASQUERADE`` is
      # a module there, and stays one.
      check default.resolved.getOrDefault("ANDROID_BINDER_IPC", "n") == "n"
      check default.resolved.getOrDefault("UHID", "n") == "n"
      check default.resolved.getOrDefault("IP_NF_TARGET_MASQUERADE", "") == "m"
      check fragmentFailures(default.resolved).len > 0

    test "the fragment only adds: nothing built in by default is lost":
      var lost: seq[string]
      for symbol, value in default.resolved:
        if value == "y" and android.resolved.getOrDefault(symbol, "") != "y":
          lost.add(symbol & "=" & android.resolved.getOrDefault(symbol, "<absent>"))
      for l in lost:
        echo "[diag] built in by default, not with the fragment: ", l
      check lost.len == 0
      for symbol in KernelAttestationSymbols:
        check android.resolved.getOrDefault(symbol, "") == "y"
      for symbol in KernelConfigDisabled:
        check android.resolved.getOrDefault(symbol, "n") != "y"

    test "pressure stall information is on without a boot parameter":
      check android.resolved.getOrDefault("PSI", "") == "y"
      check android.resolved.getOrDefault("PSI_DEFAULT_DISABLED", "n") == "n"

    test "binderfs is the only source of binder devices":
      check android.resolved.getOrDefault("ANDROID_BINDER_DEVICES", "") == "\"\""
      for (symbol, value) in KernelAndroidContainerStrings:
        check android.resolved.getOrDefault(symbol, "<absent>") ==
          "\"" & value & "\""

    test "the gate fails on a symbol demoted to a module":
      # Falsifiability floor: the same resolution with one symbol forced
      # to ``=m`` after the fragment. The checker must name it.
      let probe = resolveWith("probe-demoted", androidContainer = true,
                              extra = "--module FUSE_FS")
      check probe.resolved.getOrDefault("FUSE_FS", "") == "m"
      let failures = fragmentFailures(probe.resolved)
      check failures.len == 1
      check failures.len == 1 and failures[0].startsWith("FUSE_FS=m DEMOTED")

    test "the gate fails on a symbol olddefconfig drops":
      # Without the ENABLER ``NETFILTER_ADVANCED`` the CHECKSUM target's
      # dependency is unmet: it is requested by name and then dropped.
      let probe = resolveWith("probe-dropped", androidContainer = true,
                              extra = "--disable NETFILTER_ADVANCED")
      check probe.requested.getOrDefault("NETFILTER_XT_TARGET_CHECKSUM", "") == "y"
      check not probe.resolved.hasKey("NETFILTER_XT_TARGET_CHECKSUM")
      var named = false
      for f in fragmentFailures(probe.resolved):
        if f.startsWith("NETFILTER_XT_TARGET_CHECKSUM DROPPED"):
          named = true
      check named

  removeDir(workRoot)

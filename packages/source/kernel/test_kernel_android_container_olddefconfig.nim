## Opt-in gate: the Android container fragment (``KernelConfigAndroidContainer``
## in ``repro.nim``) really resolves to built-in symbols. It runs the recipe's
## configuration phase with the fragment switched on — ``defconfig``, the
## rendered ``scripts/config`` line, ``olddefconfig`` — against the recipe's
## pinned source, and fails on any symbol of the fragment that the resolved
## ``.config`` dropped (absent or ``n``) or demoted (``m``).
##
## ``=m`` is a failure, not a variant of success: the attested boot loads no
## modules, so a feature built as a module is a feature that kernel lacks.
##
## Opt-in, because the fragment is off by default and each run costs three
## configuration passes over a real kernel tree (~10 s each):
##
##     REPRO_KERNEL_ANDROID_CONTAINER_OLDDEFCONFIG=1 \
##       REPRO_KERNEL_SRC=<linux-6.6.142 tree> just test-package kernel
##
## Unset, every check below is reported as skipped, never as passed.
## ``kernel_config_resolution.nim`` says where the source tree comes from
## when ``REPRO_KERNEL_SRC`` is unset.
##
## No mocking: real kernel source, real ``make``, real ``scripts/config``,
## real ``olddefconfig``.

import std/[os, strutils, tables, unittest]

# Side-effect import: registers the fetch spec and versions, and brings in
# the configuration constants and the renderer the build uses.
import ./repro
import ./kernel_config_resolution

const OptInEnv = "REPRO_KERNEL_ANDROID_CONTAINER_OLDDEFCONFIG"

proc resolveInto(prefix, srcDir, workDir, cmd: string):
    tuple[requested, resolved: Table[string, string]] =
  ## The recipe's configuration phase with ``cmd`` as its ``scripts/config``
  ## step, in a fresh output tree. Returns the configuration as requested
  ## (after ``scripts/config``) and as resolved (after ``olddefconfig``).
  removeDir(workDir)
  createDir(workDir)
  let defconfig = kbuild(prefix, srcDir, workDir, "defconfig")
  doAssert defconfig.code == 0, "make defconfig failed:\n" & defconfig.output
  let applied = run(cmd)
  doAssert applied.code == 0, "scripts/config failed:\n" & applied.output
  result.requested = parseConfig(workDir / ".config")
  let old = kbuild(prefix, srcDir, workDir, "olddefconfig")
  doAssert old.code == 0, "make olddefconfig failed:\n" & old.output
  result.resolved = parseConfig(workDir / ".config")

if getEnv(OptInEnv) != "1":
  suite "Android container fragment resolves to built-in symbols (opt-in)":
    test "olddefconfig with the fragment on":
      echo "[skip] opt-in: set " & OptInEnv & "=1 to run the kernel's " &
        "configuration phase with the Android container fragment on " &
        "(and " & KernelSrcEnv & "=<linux tree> to skip the download)."
      skip()
else:
  let version = pinnedVersion()
  let srcDir = kernelSourceDir(version)
  let prefix = hostToolPrefix()
  let workRoot = getTempDir() / "repro-kernel-android-gate-" &
    $getCurrentProcessId()
  echo "[info] kernel source: ", srcDir
  echo "[info] resolving configurations under: ", workRoot

  proc render(workDir: string; androidContainer: bool): string =
    kernelConfigCommand(srcDir / "scripts" / "config", workDir / ".config",
                        androidContainer = androidContainer)

  let androidDir = workRoot / "android"
  let android = resolveInto(prefix, srcDir, androidDir,
                            render(androidDir, androidContainer = true))
  let defaultDir = workRoot / "default"
  let stock = resolveInto(prefix, srcDir, defaultDir,
                            render(defaultDir, androidContainer = false))

  suite "Android container fragment resolves to built-in symbols (opt-in)":

    test "every symbol of the fragment is y in the RESOLVED configuration":
      var dropped, demoted: seq[string]
      for symbol in KernelAndroidContainerSymbols:
        case android.resolved.getOrDefault(symbol, "")
        of "y": discard
        of "m": demoted.add(describe(android.resolved, symbol))
        else: dropped.add(describe(android.resolved, symbol))
      for d in dropped:
        echo "[diag] dropped by olddefconfig: ", d
      for d in demoted:
        echo "[diag] demoted to a module (the attested boot loads none): ", d
      check dropped.len == 0
      check demoted.len == 0

    test "every requested symbol was requested as y":
      # Witness that the check above read what the renderer asked for: a
      # request the renderer did not make, or made as ``m``, would make a
      # green result above say nothing about the fragment.
      for symbol in KernelConfigAndroidContainer:
        check android.requested.getOrDefault(symbol, "") == "y"

    test "the verdict was taken from the resolved config, not the requested one":
      # Kconfig ``select``s these tristates while resolving the request.
      # They are never requested, and x86_64 defconfig leaves them modular,
      # so finding them built in proves which file was read.
      # (``NF_NAT_MASQUERADE`` is a selected bool that defconfig already
      # turns on, so it witnesses nothing here; the first test checks it.)
      for selected in ["NETFILTER_XT_NAT", "NETFILTER_XT_TARGET_MASQUERADE"]:
        check selected notin KernelConfigAndroidContainer
        check selected in KernelAndroidContainerSymbols
        check android.requested.getOrDefault(selected, "n") != "y"
        check android.resolved.getOrDefault(selected, "") == "y"

    test "pressure stall information is on without a boot parameter":
      check android.resolved.getOrDefault("PSI", "") == "y"
      check android.resolved.getOrDefault("PSI_DEFAULT_DISABLED", "n") == "n"

    test "the fragment leaves the image kernel's own configuration intact":
      var wrong: seq[string]
      for symbol in KernelAttestationSymbols:
        if android.resolved.getOrDefault(symbol, "") != "y":
          wrong.add("required y, got " & describe(android.resolved, symbol))
      for symbol in KernelConfigDisabled:
        if android.resolved.getOrDefault(symbol, "n") == "y":
          wrong.add("required off, got " & describe(android.resolved, symbol))
      for (symbol, value) in KernelConfigStrings:
        if android.resolved.getOrDefault(symbol, "") != "\"" & value & "\"":
          wrong.add("required \"" & value & "\", got " &
                    describe(android.resolved, symbol))
      for w in wrong:
        echo "[diag] image-kernel symbol: ", w
      check wrong.len == 0

    test "the default kernel does not carry the fragment":
      # The fragment is off by default: the default configuration phase
      # must resolve without the container-only symbols built in.
      for symbol in ["ANDROID_BINDER_IPC", "ANDROID_BINDERFS", "PSI",
                     "DMABUF_HEAPS", "UHID", "NETFILTER_XT_TARGET_CHECKSUM"]:
        check stock.resolved.getOrDefault(symbol, "n") != "y"
      # And off means the same request as before the fragment existed.
      check render(defaultDir, androidContainer = false) ==
        kernelConfigCommand(srcDir / "scripts" / "config",
                            defaultDir / ".config")

    test "olddefconfig would drop CHECKSUM without its enabler, and does not here":
      # The failure mode the enabler exists for, exercised rather than
      # described: request the fragment without ``NETFILTER_ADVANCED`` and
      # the CHECKSUM target vanishes although it was asked for by name.
      let probeDir = workRoot / "probe"
      var args = @[render(probeDir, androidContainer = false)]
      for symbol in KernelConfigAndroidContainer:
        if symbol == "NETFILTER_ADVANCED":
          continue
        args.add("--enable " & symbol)
      let probe = resolveInto(prefix, srcDir, probeDir, args.join(" "))
      check probe.requested.getOrDefault("NETFILTER_XT_TARGET_CHECKSUM",
                                         "") == "y"
      check probe.resolved.getOrDefault("NETFILTER_XT_TARGET_CHECKSUM",
                                        "n") != "y"
      check android.resolved.getOrDefault("NETFILTER_XT_TARGET_CHECKSUM",
                                          "") == "y"

  removeDir(workRoot)

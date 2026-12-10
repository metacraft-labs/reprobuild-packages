## Shared by the kernel recipe's configuration gates: find the recipe's
## pinned kernel source, run its configuration phase (``defconfig``, the
## rendered ``scripts/config`` line, ``olddefconfig``) against it, and read
## the resolved ``.config``.
##
## Not a test itself (no ``test_`` prefix): the gates beside it import it.
##
## The source tree is looked up in this order and only fetched as a last
## resort:
##
##   1. ``$REPRO_KERNEL_SRC``
##   2. the recipe's own extracted tree, ``packages/source/kernel/src``
##   3. ``$XDG_CACHE_HOME/reprobuild-packages/kernel-src/linux-<version>``
##   4. a fresh download of the recipe's pinned tarball into (3),
##      sha256-verified against ``registeredFetchSpec("kernelSource")``
##
## ``flex``/``bison``/``bc`` are kbuild host-tool prerequisites of the
## configuration phase. If they are not on ``PATH`` they are borrowed
## through ``nix shell`` rather than failing, which is what makes the gates
## runnable from an ambient workspace shell.

import std/[os, osproc, strutils, tables]

import repro_project_dsl

# Side-effect import: registers the fetch spec and versions read below.
import ./repro

const
  PackageName* = "kernelSource"
  RecipeDir* = currentSourcePath().parentDir()
  KernelSrcEnv* = "REPRO_KERNEL_SRC"

proc pinnedVersion*(): string =
  let vs = registeredVersions(PackageName)
  doAssert vs.len == 1, "kernelSource must declare exactly one version"
  vs[0].version

proc versionAtLeast*(version: string; major, minor: int): bool =
  let parts = version.split('.')
  doAssert parts.len >= 2, "unparseable kernel version: " & version
  let maj = parseInt(parts[0])
  let min = parseInt(parts[1])
  maj > major or (maj == major and min >= minor)

proc run*(cmd: string): tuple[output: string, code: int] =
  let r = execCmdEx(cmd)
  (output: r.output, code: r.exitCode)

proc shellQuote*(s: string): string =
  "'" & s.replace("'", "'\\''") & "'"

proc hostToolPrefix*(): string =
  ## kbuild's configuration phase needs ``flex`` and ``bison`` to build
  ## ``scripts/kconfig/conf``, and ``bc`` for ``kernel/timeconst.bc``.
  ## Use them from ``PATH`` when they are there; otherwise borrow them,
  ## rather than turning a missing dev-shell entry into a red gate.
  if findExe("flex").len > 0 and findExe("bison").len > 0 and
     findExe("bc").len > 0:
    return ""
  let nix = findExe("nix")
  doAssert nix.len > 0,
    "the kernel configuration phase needs flex, bison and bc on PATH " &
    "(or `nix` available to borrow them). Remedy: enter a shell that " &
    "provides them, e.g. `nix shell nixpkgs#flex nixpkgs#bison nixpkgs#bc`."
  shellQuote(nix) & " shell nixpkgs#flex nixpkgs#bison nixpkgs#bc --command "

proc looksLikeKernelTree*(dir: string): bool =
  dir.len > 0 and fileExists(dir / "Makefile") and
    dirExists(dir / "scripts" / "kconfig") and
    fileExists(dir / "scripts" / "config")

proc cacheRoot(): string =
  let xdg = getEnv("XDG_CACHE_HOME")
  let base = if xdg.len > 0: xdg else: getHomeDir() / ".cache"
  base / "reprobuild-packages" / "kernel-src"

proc fetchAndExtract(version: string): string =
  ## Last resort. Downloads the tarball the recipe pins, verifies its
  ## sha256 against the recipe's own ``fetch:`` block (so a gate can
  ## never be fed a different kernel than the build uses), and extracts
  ## it into the cache.
  let spec = registeredFetchSpec(PackageName)
  let root = cacheRoot()
  createDir(root)
  let tarball = root / "linux-" & version & ".tar.xz"
  if not fileExists(tarball):
    let curl = findExe("curl")
    doAssert curl.len > 0,
      "no kernel source found and `curl` is unavailable to fetch it. " &
      "Remedy: set " & KernelSrcEnv & "=<path-to-linux-" & version &
      "> to an extracted upstream tree."
    let part = tarball & ".part"
    removeFile(part)
    echo "[info] fetching ", spec.url
    let dl = run(shellQuote(curl) & " -fL --retry 3 -o " &
                 shellQuote(part) & " " & shellQuote(spec.url))
    doAssert dl.code == 0,
      "failed to fetch " & spec.url & ":\n" & dl.output
    moveFile(part, tarball)
  let sum = run("sha256sum " & shellQuote(tarball))
  doAssert sum.code == 0, "sha256sum failed:\n" & sum.output
  let got = sum.output.strip().split(' ')[0]
  doAssert got == spec.hashHex,
    "the cached kernel tarball does not match the recipe's pin.\n" &
    "  expected " & spec.hashHex & "\n  got      " & got & "\n" &
    "Remedy: delete " & tarball & " and re-run."
  let dest = root / "linux-" & version
  if not looksLikeKernelTree(dest):
    echo "[info] extracting ", tarball
    let ex = run("tar -x -f " & shellQuote(tarball) & " -C " &
                 shellQuote(root))
    doAssert ex.code == 0, "failed to extract " & tarball & ":\n" & ex.output
  dest

proc kernelSourceDir*(version: string): string =
  let fromEnv = getEnv(KernelSrcEnv)
  if fromEnv.len > 0:
    doAssert looksLikeKernelTree(fromEnv),
      KernelSrcEnv & "=" & fromEnv & " is not a Linux source tree"
    return fromEnv
  let recipeSrc = RecipeDir / "src"
  if looksLikeKernelTree(recipeSrc):
    return recipeSrc
  let cached = cacheRoot() / "linux-" & version
  if looksLikeKernelTree(cached):
    return cached
  fetchAndExtract(version)

proc parseConfig*(path: string): Table[string, string] =
  ## ``CONFIG_X=y`` -> ``"y"``; ``# CONFIG_X is not set`` -> ``"n"``.
  ## Symbols absent from the file are absent from the table, which is a
  ## THIRD state and the one ``olddefconfig`` leaves behind when it drops
  ## a symbol whose dependencies are unmet.
  result = initTable[string, string]()
  for rawLine in lines(path):
    let line = rawLine.strip()
    if line.startsWith("CONFIG_"):
      let eq = line.find('=')
      if eq > 0:
        result[line[7 ..< eq]] = line[eq + 1 .. ^1]
    elif line.startsWith("# CONFIG_") and line.endsWith(" is not set"):
      let name = line[9 ..< line.len - len(" is not set")]
      result[name] = "n"

proc describe*(cfg: Table[string, string]; symbol: string): string =
  if cfg.hasKey(symbol): symbol & "=" & cfg[symbol]
  else: symbol & " ABSENT (dropped by olddefconfig or unknown to Kconfig)"

proc kbuild*(prefix, srcDir, workDir, target: string):
    tuple[output: string, code: int] =
  ## ``make <target>`` for x86_64 with the output tree in ``workDir``, so
  ## the source tree is never written to.
  run(prefix & "make -C " & shellQuote(srcDir) & " O=" &
      shellQuote(workDir) & " ARCH=x86_64 " & target)

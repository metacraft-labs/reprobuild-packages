## The xz this recipe builds, run against known data: compress and
## decompress round trips (single- and multithreaded), upstream's own
## ``good-1-check-sha256.xz`` test vector and a corrupted copy of it, and
## the version the binary and its liblzma report.
##
## It runs the xz a build of this recipe installed, never whatever ``xz`` is
## on PATH. ``REPRO_PACKAGE_TESTS_XZ_PREFIX=<prefix>`` names the install
## prefix that holds ``bin/xz`` and ``lib/liblzma.so*`` (an install
## mirror's ``usr``); without it, the recipe's own install mirror
## (``.repro/output/install/usr`` beside this file) is used once a
## ``repro build`` of the recipe has produced one. With neither, each case
## is skipped and says so. A prefix that is named but holds no ``bin/xz``
## fails. ``lib/`` goes first on ``LD_LIBRARY_PATH``, so the CLI runs
## against the liblzma of the same build, and the version case checks
## that it did.

import std/[os, osproc, strutils, tempfiles, unittest]

import repro_project_dsl

import ./repro

const PrefixVariable = "REPRO_PACKAGE_TESTS_XZ_PREFIX"

## Upstream's test vector ``tests/files/good-1-check-sha256.xz`` from the
## xz 5.8.5 release (identical in the ``v5.8.5`` tag): one Stream with one
## Block of two uncompressed LZMA2 chunks and a SHA-256 check, per the
## README beside it.
const GoodCheckSha256Hex =
  "fd377a585a00000ae1fb0ca10200210108000000d80f231301000548656c6c6f0a" &
  "020006576f726c64210a008e5935e7e13368cd9688fe8f48a0955293676a021562" &
  "582c7e848dafe13fb0460001400d93864eae189b4b9a01000000000a595a"
const GoodCheckSha256Content = "Hello\nWorld!\n"
## The SHA-256 of that content: the vector's own Check field.
const GoodCheckSha256Check =
  "8e5935e7e13368cd9688fe8f48a0955293676a021562582c7e848dafe13fb046"

proc fromHex(hex: string): string =
  result = newString(hex.len div 2)
  for i in 0 ..< result.len:
    result[i] = char(parseHexInt(hex[2 * i .. 2 * i + 1]))

proc builtPrefix(): string =
  let configured = getEnv(PrefixVariable)
  if configured.len > 0:
    return configured
  let mirror = currentSourcePath.parentDir / ".repro" / "output" /
    "install" / "usr"
  if fileExists(mirror / "bin" / "xz"):
    return mirror
  ""

let prefix = builtPrefix()
const SkipReason = "no built xz: set " & PrefixVariable &
  " to the install prefix of a build of this recipe, or `repro build` it"

proc runXz(args: openArray[string]; stdoutTo = ""):
    tuple[output: string, exitCode: int] =
  ## Runs the built xz with ``args``. The returned output is stderr and,
  ## unless ``stdoutTo`` names a file to write it to, stdout.
  var command = "LD_LIBRARY_PATH=" & quoteShell(prefix / "lib") & " " &
    quoteShellCommand(@[prefix / "bin" / "xz"] & @args)
  if stdoutTo.len > 0:
    command.add(" > " & quoteShell(stdoutTo))
  result = execCmdEx(command)
  checkpoint "xz " & args.join(" ") & " -> " & $result.exitCode & ": " &
    result.output.strip()

proc listFields(path: string): seq[string] =
  ## The ``file`` line of ``xz --robot --list``: streams, blocks,
  ## compressed size, uncompressed size, ratio, check, padding.
  let listed = runXz(["--robot", "--list", path])
  doAssert listed.exitCode == 0, listed.output
  for line in listed.output.splitLines():
    let fields = line.split('\t')
    if fields.len > 1 and fields[0] == "file":
      return fields[1 .. ^1]
  raise newException(ValueError, "no file line in: " & listed.output)

proc sampleData(size: int): string =
  ## Deterministic input that mixes compressible text with incompressible
  ## pseudo-random bytes (a fixed-seed LCG), so the encoder takes both its
  ## LZMA and its uncompressed-chunk paths.
  result = newStringOfCap(size + 65536)
  var state = 0x2545F4914F6CDD1D'u64
  let line = "The quick brown fox jumps over the lazy dog 0123456789\n"
  while result.len < size:
    for _ in 0 ..< 1024:
      result.add(line)
    for _ in 0 ..< 16384:
      state = state * 6364136223846793005'u64 + 1442695040888963407'u64
      result.add(char((state shr 56) and 0xff'u64))
  result.setLen(size)

suite "xzSource — the built xz on known data":

  test "the built xz and its liblzma report the pinned version":
    if prefix.len == 0:
      skip(SkipReason)
    else:
      require fileExists(prefix / "bin" / "xz")
      let versions = registeredVersions("xzSource")
      require versions.len == 1
      let pinned = versions[0].version
      let reported = runXz(["--version"])
      check reported.exitCode == 0
      let lines = reported.output.strip().splitLines()
      check ("xz (XZ Utils) " & pinned) in lines
      check ("liblzma " & pinned) in lines

  test "upstream's good-1-check-sha256.xz decodes to its documented content":
    if prefix.len == 0:
      skip(SkipReason)
    else:
      let dir = createTempDir("repro-xz-vector-", "")
      defer: removeDir(dir)
      let vector = dir / "good-1-check-sha256.xz"
      writeFile(vector, fromHex(GoodCheckSha256Hex))
      check runXz(["--test", vector]).exitCode == 0
      let decoded = dir / "decoded"
      check runXz(["--decompress", "--stdout", vector],
        stdoutTo = decoded).exitCode == 0
      check readFile(decoded) == GoodCheckSha256Content
      let fields = listFields(vector)
      require fields.len >= 6
      check fields[0] == "1"    # streams
      check fields[1] == "1"    # blocks
      check fields[2] == "96"   # compressed bytes
      check fields[3] == "13"   # uncompressed bytes
      check fields[5] == "SHA-256"

  test "a corrupted check value is refused, not decoded":
    if prefix.len == 0:
      skip(SkipReason)
    else:
      let dir = createTempDir("repro-xz-corrupt-", "")
      defer: removeDir(dir)
      var bytes = fromHex(GoodCheckSha256Hex)
      let checkAt = bytes.find(fromHex(GoodCheckSha256Check))
      require checkAt > 0
      bytes[checkAt] = char(ord(bytes[checkAt]) xor 1)
      let corrupt = dir / "corrupt.xz"
      writeFile(corrupt, bytes)
      let tested = runXz(["--test", corrupt])
      check tested.exitCode == 1
      check "Compressed data is corrupt" in tested.output
      check runXz(["--decompress", "--stdout", corrupt],
        stdoutTo = dir / "out").exitCode == 1

  test "round trips at several presets with every integrity check":
    if prefix.len == 0:
      skip(SkipReason)
    else:
      let dir = createTempDir("repro-xz-roundtrip-", "")
      defer: removeDir(dir)
      let original = sampleData(1 shl 20)
      let input = dir / "input"
      writeFile(input, original)
      for (preset, integrity, listed) in [("-0", "crc32", "CRC32"),
          ("-6", "crc64", "CRC64"), ("-9e", "sha256", "SHA-256"),
          ("-1", "none", "None")]:
        let packed = dir / ("input" & preset & ".xz")
        check runXz(["--compress", "--stdout", "--threads=1", preset,
          "--check=" & integrity, input], stdoutTo = packed).exitCode == 0
        check getFileSize(packed) < original.len
        check runXz(["--test", packed]).exitCode == 0
        check listFields(packed)[5] == listed
        let unpacked = dir / ("output" & preset)
        check runXz(["--decompress", "--stdout", packed],
          stdoutTo = unpacked).exitCode == 0
        check readFile(unpacked) == original

  test "the multithreaded encoder and decoder round trip many blocks":
    # The threaded decoder is the code CVE-2025-31115 is in; this drives it
    # on a valid multi-block stream and on a truncated one.
    if prefix.len == 0:
      skip(SkipReason)
    else:
      let dir = createTempDir("repro-xz-threads-", "")
      defer: removeDir(dir)
      let original = sampleData(4 shl 20)
      let input = dir / "input"
      writeFile(input, original)
      let packed = dir / "input.xz"
      check runXz(["--compress", "--stdout", "--threads=4",
        "--block-size=262144", "-6", input], stdoutTo = packed).exitCode == 0
      let blocks = parseInt(listFields(packed)[1])
      check blocks >= 16
      for threads in ["--threads=4", "--threads=1"]:
        let unpacked = dir / ("output" & threads)
        check runXz(["--decompress", "--stdout", threads, packed],
          stdoutTo = unpacked).exitCode == 0
        check readFile(unpacked) == original
      let whole = readFile(packed)
      let truncated = dir / "truncated.xz"
      writeFile(truncated, whole[0 ..< whole.len div 2])
      let refused = runXz(["--decompress", "--stdout", "--threads=4",
        truncated], stdoutTo = dir / "partial")
      check refused.exitCode == 1
      check "Unexpected end of input" in refused.output

  test "the legacy .lzma format round trips":
    if prefix.len == 0:
      skip(SkipReason)
    else:
      let dir = createTempDir("repro-xz-lzma-", "")
      defer: removeDir(dir)
      let original = sampleData(256 shl 10)
      let input = dir / "input"
      writeFile(input, original)
      let packed = dir / "input.lzma"
      check runXz(["--compress", "--stdout", "--format=lzma", input],
        stdoutTo = packed).exitCode == 0
      let unpacked = dir / "output"
      check runXz(["--decompress", "--stdout", "--format=lzma", packed],
        stdoutTo = unpacked).exitCode == 0
      check readFile(unpacked) == original

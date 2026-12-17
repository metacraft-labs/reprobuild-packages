"""Build and run a small OpenAL program against the catalog's openal-soft only.

Run the source recipe first (`repro build packages/source/openal-soft`). This
control compiles `openal_consumer.c` with the C compiler openal-soft's own
build recorded, against the headers and `libopenal.so` that build installed,
and runs it. The program renders a tone through OpenAL Soft's loopback
device, so it needs no audio hardware or sound server.

It passes only if:

* the program links and runs, and every check in it passes;
* `libopenal.so.1` and the libraries it pulls in resolve to catalog installs,
  never to the host's /usr or /lib;
* openal-soft's CMake cache records no header or library under the host's
  /usr or /lib (its ALSA probe settled on the catalog's alsa-lib);
* with the recipe's `AL/al.h` held back, the same compile fails instead of
  finding another OpenAL (no ambient fallback);
* with the recipe's `libopenal.so` held back, the same link fails.

Only this control's own build directory is written; produced files that it
holds back are renamed and always restored. Prints the receipt's path.
"""

import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile


def digest(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


# A configure probe that settled on the host: a header or library path under
# /usr or /lib, as a value, a list element or an -I/-L flag.
HOST_PATH = re.compile(r"(?:^|[=;\s]|-[IL])(/usr(?:/local)?/(?:include|lib)\S*|/lib\S*)")


def cmake_cache(recipe):
    """The CMake cache of a recipe's build. `cmake_package` configures in
    `build/` beside the recipe (a target-keyed subdirectory when cross
    building)."""
    found = sorted(recipe.glob("build/**/CMakeCache.txt"),
                   key=lambda path: (len(path.parts), str(path)))
    assert found, f"{recipe.name}'s build recorded no CMakeCache.txt"
    return found[0]


def host_paths(cache):
    """Cache entries whose value names a host header or library. GNUInstallDirs'
    CMAKE_INSTALL_* entries are install destinations, not probe results
    (CMAKE_INSTALL_OLDINCLUDEDIR defaults to /usr/include)."""
    hits = []
    for line in cache.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith(("//", "#", "CMAKE_INSTALL_")) or "=" not in line:
            continue
        if HOST_PATH.search(line.split("=", 1)[1]):
            hits.append(line)
    return hits


def main():
    here = pathlib.Path(__file__).resolve().parent
    recipe = here.parent
    source_root = recipe.parent
    prefix = recipe / ".repro/output/install/usr"
    header = prefix / "include/AL/al.h"
    library = prefix / "lib/libopenal.so"
    assert header.is_file() and library.exists(), (
        "build packages/source/openal-soft first")
    catalog_libdirs = sorted(
        str(path) for path in source_root.glob("*/.repro/output/install/usr/lib")
        if path.is_dir())
    cache = cmake_cache(recipe)
    hits = host_paths(cache)
    assert not hits, f"{cache}: configure found host paths {hits}"
    compiler = None
    for line in cache.read_text(encoding="utf-8").splitlines():
        if line.startswith(("CMAKE_C_COMPILER:FILEPATH=", "CMAKE_C_COMPILER:STRING=")):
            compiler = pathlib.Path(line.split("=", 1)[1])
    assert compiler and compiler.is_absolute() and compiler.is_file(), (
        "openal-soft's build must record its C compiler")

    logs = source_root.parent.parent / "build/test-logs"
    logs.mkdir(parents=True, exist_ok=True)
    work = pathlib.Path(tempfile.mkdtemp(prefix="openal-consumer-", dir=logs))
    binary = work / "openal_consumer"
    command = [str(compiler), "-std=gnu11", f"-I{prefix / 'include'}",
               str(here / "openal_consumer.c"), "-o", str(binary),
               f"-L{prefix / 'lib'}", "-lopenal", "-lm",
               *[f"-Wl,-rpath,{d}" for d in catalog_libdirs],
               *[f"-Wl,-rpath-link,{d}" for d in catalog_libdirs]]
    outcomes = []

    def run(argv, name):
        log = work / (name + ".log")
        with log.open("wb") as stream:
            result = subprocess.run(argv, stdout=stream, stderr=subprocess.STDOUT,
                                    timeout=120, check=False)
        outcomes.append({"name": name, "argv": argv, "exitCode": result.returncode,
                         "log": str(log), "logSha256": digest(log)})
        return result.returncode, log.read_text(encoding="utf-8", errors="replace")

    code, text = run(command, "compile-positive")
    assert code == 0, f"the consumer did not compile and link:\n{text}"
    code, text = run([str(binary)], "execute-positive")
    print(text)
    assert code == 0, "the consumer's checks failed; see the log above"
    code, ldd = run(["ldd", str(binary)], "ldd")
    assert code == 0
    resolved = {}
    for line in ldd.splitlines():
        match = re.match(r"\s*(\S+) => (\S+)", line)
        if match:
            resolved[match.group(1)] = match.group(2)
    assert "libopenal.so.1" in resolved, "the consumer does not link libopenal"
    for soname, path in resolved.items():
        if soname.startswith(("libopenal", "libasound", "libpulse", "libpipewire",
                              "libdbus", "libsndfile")):
            assert any(path.startswith(d + "/") for d in catalog_libdirs), (
                f"{soname} resolves to {path}, outside the catalog")

    for held_path, name, needle in [(header, "missing-header", "al.h"),
                                    (library, "missing-library", "openal")]:
        held = held_path.with_name(held_path.name + ".control-held")
        assert not held.exists()
        held_path.rename(held)
        try:
            # A separate output, so the failed link cannot delete the
            # consumer built above.
            control = [str(work / name) if arg == str(binary) else arg
                       for arg in command]
            code, text = run(control, name)
            assert code != 0 and needle in text, (
                f"with {held_path.name} held back the build found another OpenAL")
        finally:
            held.rename(held_path)
    assert binary.is_file()

    receipt = {
        "compiler": str(compiler), "compilerSha256": digest(compiler),
        "consumerSourceSha256": digest(here / "openal_consumer.c"),
        "recipeSha256": digest(recipe / "repro.nim"),
        "libopenal": resolved.get("libopenal.so.1"),
        "catalogLibraryDirs": catalog_libdirs,
        "binarySha256": digest(binary),
        "commands": outcomes,
    }
    (work / "qualification.json").write_text(
        json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(work / "qualification.json")


if __name__ == "__main__":
    sys.exit(main())

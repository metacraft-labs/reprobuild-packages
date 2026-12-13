"""Build and run small OpenAL programs against the catalog's openal-soft only.

Run the source recipe first (`repro build packages/source/openal-soft`). This
control then checks the install the way its consumers reach it:

* `openal_consumer.c`, compiled with the C compiler openal-soft's own build
  recorded against the headers and `libopenal.so` that build installed,
  renders a tone through OpenAL Soft's loopback device (no audio hardware or
  sound server needed) and every check in it passes;
* a CMake project that calls `find_package(OpenAL REQUIRED)`, as
  libkdegames does, configures with this install as its only prefix
  (`CMAKE_PREFIX_PATH`, the host's prefixes ignored), finds `al.h` and
  `libopenal` there, and its build of the same program runs;
* `pkg-config openal` answers from this install's `openal.pc` alone;
* `libopenal.so.1` and the libraries it pulls in resolve to catalog
  installs, never to the host's /usr or /lib;
* openal-soft's CMake cache records no header or library under the host's
  /usr or /lib (its ALSA probe settled on the catalog's alsa-lib);
* negative controls: with the recipe's `AL/al.h` held back the compile
  fails, with its `libopenal.so` held back the link fails, and without this
  install on `CMAKE_PREFIX_PATH` the CMake project fails to configure: none
  of them finds another OpenAL.

Only this control's own build directory is written; produced files that it
holds back are renamed and always restored. Prints the receipt's path.
"""

import hashlib
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile


def digest(path):
    return hashlib.sha256(pathlib.Path(path).read_bytes()).hexdigest()


# A configure probe that settled on the host: a header or library path under
# /usr or /lib, as a value, a list element or an -I/-L flag.
HOST_PATH = re.compile(r"(?:^|[=;\s]|-[IL])(/usr(?:/local)?/(?:include|lib)\S*|/lib\S*)")

HOST_PREFIXES = "/;/usr;/usr/local;/opt"

CMAKE_PROJECT = """cmake_minimum_required(VERSION 3.16)
project(openal_find_consumer C)
find_package(OpenAL REQUIRED)
message(STATUS "OPENAL_INCLUDE_DIR=${OPENAL_INCLUDE_DIR}")
message(STATUS "OPENAL_LIBRARY=${OPENAL_LIBRARY}")
add_executable(openal_find_consumer "%s")
target_include_directories(openal_find_consumer PRIVATE ${OPENAL_INCLUDE_DIR})
target_link_libraries(openal_find_consumer PRIVATE ${OPENAL_LIBRARY} m)
"""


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


def cache_value(cache, key):
    for line in cache.read_text(encoding="utf-8").splitlines():
        if line.startswith(key + ":"):
            return line.split("=", 1)[1]
    return None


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
    compiler = pathlib.Path(cache_value(cache, "CMAKE_C_COMPILER") or "")
    assert compiler.is_absolute() and compiler.is_file(), (
        "openal-soft's build must record its C compiler")
    cmake = pathlib.Path(cache_value(cache, "CMAKE_COMMAND") or "")
    assert cmake.is_absolute() and cmake.is_file(), (
        "openal-soft's build must record its CMake")
    ninja = cache_value(cache, "CMAKE_MAKE_PROGRAM")

    logs = source_root.parent.parent / "build/test-logs"
    logs.mkdir(parents=True, exist_ok=True)
    work = pathlib.Path(tempfile.mkdtemp(prefix="openal-consumer-", dir=logs))
    binary = work / "openal_consumer"
    rpaths = [f"-Wl,-rpath,{d}" for d in catalog_libdirs]
    rpath_links = [f"-Wl,-rpath-link,{d}" for d in catalog_libdirs]
    command = [str(compiler), "-std=gnu11", "-DOPENAL_AL_PREFIX",
               f"-I{prefix / 'include'}",
               str(here / "openal_consumer.c"), "-o", str(binary),
               f"-L{prefix / 'lib'}", "-lopenal", "-lm", *rpaths, *rpath_links]
    outcomes = []

    def run(argv, name, env=None, cwd=None):
        log = work / (name + ".log")
        with log.open("wb") as stream:
            result = subprocess.run(argv, stdout=stream, stderr=subprocess.STDOUT,
                                    env=env, cwd=cwd, timeout=300, check=False)
        outcomes.append({"name": name, "argv": argv, "exitCode": result.returncode,
                         "log": str(log), "logSha256": digest(log)})
        return result.returncode, log.read_text(encoding="utf-8", errors="replace")

    def check_resolution(target, name):
        code, ldd = run(["ldd", str(target)], name)
        assert code == 0, ldd
        resolved = {}
        for line in ldd.splitlines():
            match = re.match(r"\s*(\S+) => (\S+)", line)
            if match:
                resolved[match.group(1)] = match.group(2)
        assert "libopenal.so.1" in resolved, f"{target.name} does not link libopenal"
        for soname, path in resolved.items():
            if soname.startswith(("libopenal", "libasound", "libpulse",
                                  "libpipewire", "libdbus", "libsndfile")):
                assert any(path.startswith(d + "/") for d in catalog_libdirs), (
                    f"{soname} resolves to {path}, outside the catalog")
        return resolved

    # 1. By hand, with the `AL/` include prefix.
    code, text = run(command, "compile-positive")
    assert code == 0, f"the consumer did not compile and link:\n{text}"
    code, text = run([str(binary)], "execute-positive")
    print(text)
    assert code == 0, "the consumer's checks failed; see the log above"
    resolved = check_resolution(binary, "ldd")

    # 2. Through CMake's FindOpenAL, as libkdegames finds it.
    project = work / "find-openal"
    project.mkdir()
    (project / "CMakeLists.txt").write_text(
        CMAKE_PROJECT % (here / "openal_consumer.c"), encoding="utf-8")
    configure = [str(cmake), "-S", str(project), "-B", str(project / "build"),
                 "-G", "Ninja", f"-DCMAKE_C_COMPILER={compiler}",
                 f"-DCMAKE_PREFIX_PATH={prefix}",
                 f"-DCMAKE_IGNORE_PREFIX_PATH={HOST_PREFIXES}"]
    if ninja:
        configure.append(f"-DCMAKE_MAKE_PROGRAM={ninja}")
    code, text = run(configure, "cmake-find-openal")
    assert code == 0, f"find_package(OpenAL) failed:\n{text}"
    found = dict(re.findall(r"-- (OPENAL_INCLUDE_DIR|OPENAL_LIBRARY)=(\S+)", text))
    assert found.get("OPENAL_INCLUDE_DIR") == str(prefix / "include/AL"), found
    assert found.get("OPENAL_LIBRARY", "").startswith(str(prefix / "lib") + "/"), found
    code, text = run([str(cmake), "--build", str(project / "build")],
                     "cmake-build")
    assert code == 0, f"the FindOpenAL consumer did not build:\n{text}"
    cmake_binary = project / "build/openal_find_consumer"
    code, text = run([str(cmake_binary)], "cmake-execute")
    assert code == 0 and "0 failure(s)" in text, text
    check_resolution(cmake_binary, "cmake-ldd")

    # 3. pkg-config answers from this install alone.
    pkg_config = shutil.which("pkg-config")
    if pkg_config:
        env = dict(os.environ, PKG_CONFIG_PATH="",
                   PKG_CONFIG_LIBDIR=str(prefix / "lib/pkgconfig"))
        code, text = run([pkg_config, "--modversion", "openal"],
                         "pkg-config-modversion", env)
        version = re.search(r'OpenalSoftVersion\*\s*=\s*"([^"]+)"',
                            (recipe / "repro.nim").read_text(encoding="utf-8"))
        assert code == 0 and text.strip() == version.group(1), text
        code, text = run([pkg_config, "--cflags", "--libs", "openal"],
                         "pkg-config-flags", env)
        # The engine's install mirror rewrites `prefix=` but keeps CMake's
        # absolute `includedir`/`libdir`, which name the build's own
        # `build/out/usr`: both are this recipe's output, never the host's.
        paths = [flag[2:] for flag in text.split() if flag.startswith(("-I", "-L"))]
        assert code == 0 and paths, text
        for path in paths:
            assert pathlib.Path(path).resolve().is_relative_to(recipe), (
                f"pkg-config openal names {path}, outside this recipe's build")

    # 4. Negative controls: hold back a produced input; the same steps fail.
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
    unprefixed = [arg for arg in configure if not arg.startswith("-DCMAKE_PREFIX_PATH=")]
    unprefixed[unprefixed.index(str(project / "build"))] = str(project / "build-unprefixed")
    code, text = run(unprefixed, "cmake-without-prefix")
    assert code != 0 and "OpenAL" in text, (
        "without the catalog prefix find_package(OpenAL) found another OpenAL")

    receipt = {
        "compiler": str(compiler), "compilerSha256": digest(compiler),
        "cmake": str(cmake),
        "consumerSourceSha256": digest(here / "openal_consumer.c"),
        "recipeSha256": digest(recipe / "repro.nim"),
        "libopenal": resolved.get("libopenal.so.1"),
        "libasound": resolved.get("libasound.so.2"),
        "findOpenAL": found,
        "catalogLibraryDirs": catalog_libdirs,
        "binarySha256": digest(binary),
        "commands": outcomes,
    }
    (work / "qualification.json").write_text(
        json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(work / "qualification.json")


if __name__ == "__main__":
    sys.exit(main())

"""Check package outputs for files outside their tree.

A package output (a recipe's `$out`, or the install tree mirrored from it)
holds what the recipe installed. A directory inside it laid out like the
root of a filesystem -- a `etc/passwd`, `etc/shadow` or `etc/group`, a `proc`
with `self` in it, a Nix store, or `home` beside `etc` or `usr` -- or a
symbolic link to `/` does not belong to the package, and the output must not
be cached or published (SEC-755). The check reads only the output itself:
it never follows a symbolic link, so a package's `etc -> /etc` link is not
read as holding `etc/passwd`.

`--allow GLOB` accepts the markers of a directory whose path relative to
the output matches GLOB (fnmatch), for a package that ships such a layout on
purpose, such as test data in `share/pkg/tests/data/root`.

With no output arguments the check scans the outputs of this checkout's
last builds: `.repro/build/from-source-custom/*` and `.repro/output`. It
exits 1 and names each marker when it finds one, or when there is nothing to
scan, and 0 otherwise.
"""

import argparse
from fnmatch import fnmatchcase
import os
import stat
from pathlib import Path
import sys


ACCOUNT_FILES = ("etc/passwd", "etc/shadow", "etc/group")
HOST_ONLY = ("proc", "sys", "dev", "boot", "home", "root")


def _lstat_entry(directory: Path, relative: str) -> os.stat_result | None:
    """The entry `relative` under `directory`, reached through real
    directories only; None when a component is missing or is a link."""
    parts = relative.split("/")
    current = directory
    for index, part in enumerate(parts):
        current = current / part
        try:
            mode = os.lstat(current)
        except OSError:
            return None
        if index < len(parts) - 1 and not stat.S_ISDIR(mode.st_mode):
            return None
    return mode


def _real_dir(directory: Path, relative: str) -> bool:
    entry = _lstat_entry(directory, relative)
    return entry is not None and stat.S_ISDIR(entry.st_mode)


def host_root_markers(output: Path, allow: tuple[str, ...] = ()
                      ) -> list[str]:
    """Each place under `output` laid out like a filesystem root, as
    `<path relative to output>: <why>`; directories matching an `allow`
    glob are left out."""
    try:
        if not stat.S_ISDIR(os.lstat(output).st_mode):
            return []
    except OSError:
        return []
    markers = []

    def report(directory: str, why: str) -> None:
        place = directory or "."
        if not any(fnmatchcase(place, pattern) for pattern in allow):
            markers.append(f"{place}: {why}")

    for current, dirs, files in os.walk(output, followlinks=False):
        here = Path(current)
        relative = here.relative_to(output).as_posix()
        relative = "" if relative == "." else relative
        names = set(dirs) | set(files)
        for name in sorted(names):
            path = here / name
            if path.is_symlink():
                target = os.readlink(path)
                if os.path.normpath(target) in ("/", "//") or \
                        target in ("/.", "/./"):
                    report(_join(relative, name), "symbolic link to /")
        for account in ACCOUNT_FILES:
            if _lstat_entry(here, account) is not None:
                report(relative, f"holds {account}")
        if _real_dir(here, "proc") and \
                _lstat_entry(here, "proc/self") is not None:
            report(relative, "holds proc/self")
        if _real_dir(here, "nix/store"):
            report(relative, "holds nix/store")
        real = {name for name in dirs if _real_dir(here, name)}
        host_dirs = sorted(name for name in HOST_ONLY if name in real)
        if host_dirs and ("etc" in real or "usr" in real):
            beside = "etc" if "etc" in real else "usr"
            report(relative, f"holds {', '.join(host_dirs)} beside {beside}")
        # Do not descend into a copied root's pseudo-filesystems.
        dirs[:] = [name for name in dirs if not (
            name in ("proc", "sys", "dev") and host_dirs)]
    return sorted(set(markers))


def _join(directory: str, name: str) -> str:
    return f"{directory}/{name}" if directory else name


def default_outputs(checkout: Path) -> list[Path]:
    build = checkout / ".repro" / "build" / "from-source-custom"
    outputs = sorted(path for path in build.glob("*") if path.is_dir()) \
        if build.is_dir() else []
    mirror = checkout / ".repro" / "output"
    if mirror.is_dir():
        outputs.append(mirror)
    return outputs


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("outputs", nargs="*", type=Path,
                        help="package output directories to scan")
    parser.add_argument("--allow", action="append", default=[],
                        metavar="GLOB",
                        help="accept markers in directories matching GLOB, "
                             "relative to the output")
    args = parser.parse_args(argv)
    outputs = args.outputs or default_outputs(
        Path(__file__).resolve().parents[1])
    if not outputs:
        print("no package outputs to scan; build a package or name its "
              "output directory", file=sys.stderr)
        return 1
    failures = []
    for output in outputs:
        if not output.is_dir():
            failures.append(f"{output}: not a directory")
            continue
        failures += [f"{output}/{marker}" for marker in
                     host_root_markers(output, tuple(args.allow))]
    for failure in failures:
        print(failure, file=sys.stderr)
    if failures:
        print("package output holds files outside its tree (SEC-755)",
              file=sys.stderr)
        return 1
    print(f"Scanned {len(outputs)} package outputs; none holds files "
          "outside its tree.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

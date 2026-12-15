"""Verify or rewrite tools/nix-arm-versions.tsv by evaluating nixpkgs.

check_catalog.py compares each recorded Nix-arm version with the release the
package's source recipe builds, offline. This script is where the recorded
versions come from: it lists the same `nixpkgs#` arms check_catalog.py does,
evaluates `<attribute>.version` at the nixpkgs revision each arm pins, and
either reports every row that differs (the default; exit 1 when any does) or
rewrites the table with `--write`, keeping each declared skew reason.

It needs `nix-instantiate`. Each revision is fetched with
`builtins.fetchTarball`, locked by the NAR hash the arm declares, so a tree
already in the store is used without a download and no experimental feature
is needed. `--nixpkgs REV=PATH` points a revision at a local checkout
instead. Nothing is built: only the attribute's `version` is evaluated, for
x86_64-linux.

`--write` keeps a declared skew only while the Nix arm and the source recipe
are still at the pair of versions the declaration accepted; otherwise it
resets the row to `-`, so the check fails until the skew is revisited.
"""

import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile

import check_catalog as catalog


EVALUATE = r"""
{ treesFile, requestsFile }:
let
  trees = builtins.fromJSON (builtins.readFile (/. + treesFile));
  requests = builtins.fromJSON (builtins.readFile (/. + requestsFile));
  source = rev: let tree = trees.${rev}; in
    if tree ? path then /. + tree.path
    else builtins.fetchTarball {
      url = "https://github.com/NixOS/nixpkgs/archive/${rev}.tar.gz";
      sha256 = tree.narHash;
    };
  pkgsAt = builtins.mapAttrs (rev: _:
    import (source rev) { system = "x86_64-linux"; config = { }; overlays = [ ]; })
    trees;
  attrPath = attribute: builtins.filter builtins.isString
    (builtins.split "\\." (builtins.head (builtins.split "\\^" attribute)));
  versionOf = pkgs: attribute:
    let
      found = builtins.foldl'
        (value: name: if value != null && value ? ${name} then value.${name} else null)
        pkgs (attrPath attribute);
      read = builtins.tryEval (
        if found == null then null
        else found.version or (builtins.parseDrvName found.name).version);
    in if read.success then read.value else null;
in map (request: request // { version = versionOf pkgsAt.${request.rev} request.attribute; })
  requests
"""


def expected_arms(root: Path, interfaces: Path, stdlib: Path):
    """The arms to record, and each package's newest source version."""
    pin = catalog.canonical_pin(stdlib)
    sources = catalog.source_recipe_versions(root)
    arms, failures = catalog.nixpkgs_arms(catalog.interface_files(interfaces, stdlib), pin)
    if failures:
        raise ValueError("\n".join(failures))
    newest = {
        package: catalog.newest_version(versions)
        for package, (versions, unreadable) in sources.items()
        if versions and not unreadable
    }
    return catalog.expected_arms(sources, arms), newest


def evaluate(arms: dict, local_trees: dict[str, str]) -> dict:
    """(package, attribute) -> the version nixpkgs gives at the arm's revision."""
    trees = {}
    for rev, nar_hash, where in arms.values():
        if rev in local_trees:
            trees[rev] = {"path": local_trees[rev]}
        elif not nar_hash:
            raise ValueError(f"{where}: no nixpkgsNarHash; pass --nixpkgs {rev}=PATH")
        else:
            trees.setdefault(rev, {"narHash": nar_hash})
    requests = [
        {"package": package, "attribute": attribute, "rev": arm[0]}
        for (package, attribute), arm in sorted(arms.items())
    ]
    with tempfile.TemporaryDirectory(prefix="nix-arm-versions-") as scratch:
        scratch_path = Path(scratch)
        (scratch_path / "evaluate.nix").write_text(EVALUATE, encoding="utf-8")
        (scratch_path / "trees.json").write_text(json.dumps(trees), encoding="utf-8")
        (scratch_path / "requests.json").write_text(json.dumps(requests), encoding="utf-8")
        completed = subprocess.run(
            ["nix-instantiate", "--eval", "--strict", "--json",
             str(scratch_path / "evaluate.nix"),
             "--argstr", "treesFile", str(scratch_path / "trees.json"),
             "--argstr", "requestsFile", str(scratch_path / "requests.json")],
            capture_output=True, text=True, check=False)
    if completed.returncode != 0:
        raise ValueError(f"nix-instantiate failed:\n{completed.stderr}")
    return {
        (item["package"], item["attribute"]): item["version"]
        for item in json.loads(completed.stdout)
    }


def table_preamble(path: Path) -> list[str]:
    """The comment block up to and including the header line."""
    preamble = []
    if not path.is_file():
        raise ValueError(f"{path}: missing; it must exist with its header line")
    for line in path.read_text(encoding="utf-8").splitlines():
        preamble.append(line)
        if line == catalog.NIX_ARM_HEADER:
            return preamble
    raise ValueError(f"{path}: the header line {catalog.NIX_ARM_HEADER!r} is missing")


def render(preamble: list[str], arms: dict, versions: dict, rows: dict,
           newest: dict) -> str:
    """The table for `arms`, keeping a declaration only for the pair of
    versions it accepted."""
    lines = list(preamble)
    for key in sorted(arms):
        package, attribute = key
        accepted = skew = catalog.NO_SKEW
        row = rows.get(key)
        pair = f"{versions[key]}..{newest.get(package)}"
        if row and row.skew != catalog.NO_SKEW and row.accepted == pair:
            accepted, skew = row.accepted, row.skew
        lines.append("\t".join(
            [package, attribute, arms[key][0], versions[key], accepted, skew]))
    return "\n".join(lines) + "\n"


def differences(arms: dict, versions: dict, rows: dict) -> list[str]:
    found = []
    for key in sorted(arms):
        package, attribute = key
        if key not in rows:
            found.append(f"{package} {attribute}: no row; nixpkgs gives {versions[key]}")
            continue
        rev, version = rows[key].rev, rows[key].version
        if rev != arms[key][0] or version != versions[key]:
            found.append(
                f"{package} {attribute}: recorded {version} at {rev}, "
                f"nixpkgs gives {versions[key]} at {arms[key][0]}")
    for key in sorted(set(rows) - set(arms)):
        found.append(f"{key[0]} {key[1]}: row matches no arm")
    return found


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", type=Path, default=catalog.REPO / "packages" / "source")
    parser.add_argument("--interfaces", type=Path, default=catalog.REPO / "packages")
    parser.add_argument("--stdlib", type=Path, default=None)
    parser.add_argument("--table", type=Path, default=catalog.NIX_ARM_VERSIONS)
    parser.add_argument("--nixpkgs", action="append", default=[], metavar="REV=PATH",
                        help="evaluate nixpkgs REV from a local tree at PATH")
    parser.add_argument("--write", action="store_true",
                        help="rewrite the table instead of reporting differences")
    arguments = parser.parse_args(argv)
    local_trees = {}
    for item in arguments.nixpkgs:
        rev, separator, path = item.partition("=")
        if not separator or not path:
            parser.error(f"--nixpkgs expects REV=PATH, got {item!r}")
        local_trees[rev] = str(Path(path).resolve())
    if not arguments.table.is_file():
        print(f"{arguments.table}: missing; it must exist with its header line",
              file=sys.stderr)
        return 1
    try:
        arms, newest = expected_arms(arguments.root, arguments.interfaces,
                                     arguments.stdlib or catalog.default_stdlib())
        versions = evaluate(arms, local_trees)
    except ValueError as error:
        print(error, file=sys.stderr)
        return 1
    unreadable = sorted(key for key, version in versions.items() if not version)
    if unreadable:
        for package, attribute in unreadable:
            print(f"{package}: nixpkgs#{attribute} has no readable version", file=sys.stderr)
        return 1
    # Whether each declaration's advisory note holds is check_catalog.py's
    # question; this script only answers whether the recorded versions do.
    rows, row_failures = catalog.read_nix_arm_versions(arguments.table, check_notes=False)
    if arguments.write:
        if row_failures:
            # A row that does not parse may hold a reason; rewriting would lose it.
            for line in row_failures:
                print(line, file=sys.stderr)
            print("Not rewriting: fix the rows above first.", file=sys.stderr)
            return 1
        preamble = table_preamble(arguments.table)
        arguments.table.write_text(
            render(preamble, arms, versions, rows, newest), encoding="utf-8")
        print(f"Wrote {len(arms)} rows to {arguments.table}.")
        return 0
    found = row_failures + differences(arms, versions, rows)
    for line in found:
        print(line, file=sys.stderr)
    if found:
        return 1
    print(f"All {len(arms)} recorded Nix-arm versions match nixpkgs.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

"""Check source recipe layout, the catalog's identity policy and that every
dependency name a recipe declares resolves to a package.

A name in a recipe's dependency block (`nativeBuildDeps:`, `buildDeps:`,
`runtimeDeps:`, any other `...Deps:` block, and `uses:`) resolves when one of
these provides it:

* a source recipe of this catalog, by its selector (`packages/source/<name>`);
  a recipe's private `...Source` identity is not a package name;
* an interface of this catalog (`packages/interfaces/*/repro.nim`) or the
  package a provisioning contribution targets (`provisioningFor "<name>"` in
  `packages/contributions/*/repro.nim`);
* a package of reprobuild's standard library
  (`libs/repro_dsl_stdlib/src/repro_dsl_stdlib/`), read from the engine
  checkout config.nims compiles against: `$REPROBUILD_SRC`, else
  `../reprobuild`.

Without this check a recipe that depends on a name nothing provides passes
until a build tries to resolve that name.
"""

import argparse
import os
from pathlib import Path
import re
import sys


PACKAGE = re.compile(r"^package\s+([A-Za-z0-9_`-]+):", re.MULTILINE)
PROVIDER_DEP = re.compile(r'^\s*"pkgconf(?:\s|")', re.MULTILINE)
# A package declaration at the top level of a module, in each spelling Nim
# accepts for its name: `package gcc:`, package `pkg-config`:, `package "7zip":`.
PROVIDED_PACKAGE = re.compile(
    r'^package\s+(?:`(?P<quoted>[^`]+)`|"(?P<string>[^"]+)"|(?P<plain>[A-Za-z0-9_]+))\s*:',
    re.MULTILINE)
CONTRIBUTION = re.compile(r'^provisioningFor\s+"(?P<name>[^"]+)"', re.MULTILINE)
DEPENDENCY_BLOCK = re.compile(
    r"^(?P<indent>[ \t]*)(?P<kind>uses|[a-z][A-Za-z]*Deps)[ \t]*:[ \t]*(?P<rest>.*)$")
SELECTOR = re.compile(r'^"(?P<selector>[^"\\]*)"[ \t]*(?:#.*)?$')
# Lines that shape a block without declaring anything: platform conditions
# (`when not defined(windows):`) and an empty block's `discard`.
STRUCTURE = re.compile(r"^(?:(?:when|elif)\b.*:|else\s*:|discard)[ \t]*(?:#.*)?$")
STDLIB = Path("libs") / "repro_dsl_stdlib" / "src" / "repro_dsl_stdlib"


def dependency_entries(source: str) -> list[tuple[int, str, str | None]]:
    """(line number, block, selector) for every entry of every dependency
    block; the selector is None for an entry that is not a string literal."""
    entries = []
    lines = source.splitlines()
    index = 0
    while index < len(lines):
        block = DEPENDENCY_BLOCK.match(lines[index])
        index += 1
        if not block:
            continue
        rest = block["rest"].strip()
        if rest and not rest.startswith("#"):
            literal = SELECTOR.match(rest)
            entries.append((index, block["kind"], literal["selector"] if literal else None))
            continue
        indent = len(block["indent"].expandtabs())
        while index < len(lines):
            line = lines[index]
            entry = line.strip()
            if entry and not entry.startswith("#"):
                if len(line.expandtabs()) - len(line.expandtabs().lstrip()) <= indent:
                    break
                if not STRUCTURE.match(entry):
                    literal = SELECTOR.match(entry)
                    entries.append(
                        (index + 1, block["kind"], literal["selector"] if literal else None))
            index += 1
    return entries


def declared_packages(path: Path) -> set[str]:
    text = path.read_text(encoding="utf-8-sig")
    return {next(name for name in match.groups() if name)
            for match in PROVIDED_PACKAGE.finditer(text)}


def catalog_packages(root: Path, recipes: list[Path]) -> set[str]:
    """The package names this catalog provides: its source selectors, its
    interfaces and the targets of its provisioning contributions."""
    names = {recipe.name for recipe in recipes if (recipe / "repro.nim").is_file()}
    for path in sorted((root.parent / "interfaces").glob("*/repro.nim")):
        names |= declared_packages(path)
    for path in sorted((root.parent / "contributions").glob("*/repro.nim")):
        names |= {match["name"] for match in
                  CONTRIBUTION.finditer(path.read_text(encoding="utf-8-sig"))}
    return names


def engine_checkout() -> Path:
    configured = os.environ.get("REPROBUILD_SRC")
    if configured:
        return Path(configured)
    return Path(__file__).resolve().parents[2] / "reprobuild"


def stdlib_packages(engine: Path) -> set[str] | None:
    """The packages reprobuild's standard library declares, or None without a
    checkout to read them from."""
    stdlib = engine / STDLIB
    if not stdlib.is_dir():
        return None
    names = set()
    for path in sorted(stdlib.rglob("*.nim")):
        names |= declared_packages(path)
    return names


def check_dependencies(root: Path, recipes: list[Path]) -> list[str]:
    provided = catalog_packages(root, recipes)
    # Source recipes by selector, as the other checks name them; interfaces
    # and contributions by their directory under the catalog.
    definitions = [(recipe.name, recipe / "repro.nim") for recipe in recipes]
    for kind in ("interfaces", "contributions"):
        definitions += [(f"{kind}/{path.parent.name}", path)
                        for path in sorted((root.parent / kind).glob("*/repro.nim"))]
    failures = []
    outside = []
    for label, definition in definitions:
        if not definition.is_file():
            continue
        source = definition.read_text(encoding="utf-8-sig")
        for line, kind, selector in dependency_entries(source):
            where = f"{label}: repro.nim:{line}: {kind}"
            words = selector.split() if selector else []
            if not words:
                failures.append(
                    f"{where} entry is not a package selector string; write the "
                    f"dependency as a string literal such as \"zlib >=1.2\"")
            elif words[0] not in provided:
                outside.append((where, words[0]))
    if outside:
        engine = engine_checkout()
        stdlib = stdlib_packages(engine)
        if stdlib is None:
            failures.append(
                f"no reprobuild checkout at {engine}: {len(outside)} dependency "
                f"names that no catalog package provides cannot be resolved "
                f"against its standard library; set REPROBUILD_SRC to the engine "
                f"checkout")
        else:
            failures += [
                f"{where} names '{name}', which no catalog recipe, interface or "
                f"contribution and no reprobuild stdlib package provides"
                for where, name in outside if name not in stdlib]
    return failures


def check_catalog(root: Path) -> tuple[int, list[str]]:
    if not root.is_dir():
        return 0, [f"{root}: missing source recipe directory"]
    recipes = sorted(
        path for path in root.iterdir() if path.is_dir() and path.name != "scripts"
    )
    failures = []
    if not recipes:
        failures.append(f"{root}: no source recipes found")
    for recipe in recipes:
        definition = recipe / "repro.nim"
        if not definition.is_file():
            failures.append(f"{recipe.name}: missing repro.nim")
            continue
        source = definition.read_text(encoding="utf-8-sig")
        if PROVIDER_DEP.search(source):
            failures.append(
                f"{recipe.name}: declare the pkg-config capability, not its pkgconf provider"
            )
        match = PACKAGE.search(source)
        if not match:
            failures.append(f"{recipe.name}: missing package declaration")
            continue
        package_name = match[1].strip("`")
        if recipe.name == "create-dmg":
            if package_name != "create-dmg":
                failures.append(
                    f"{recipe.name}: expected package identity create-dmg, got {package_name}"
                )
        elif not package_name.endswith("Source"):
            failures.append(
                f"{recipe.name}: private recipe package identity must end in Source, "
                f"got {package_name}"
            )
    failures += check_dependencies(root, recipes)
    return len(recipes), failures


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n", 1)[0])
    parser.add_argument(
        "--root", type=Path,
        default=Path(__file__).resolve().parents[1] / "packages" / "source",
    )
    count, failures = check_catalog(parser.parse_args().root)
    if failures:
        for failure in failures:
            print(failure, file=sys.stderr)
        return 1
    print(f"Validated {count} source recipes with private implementation identities "
          f"and resolvable dependencies.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

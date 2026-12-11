"""Check source recipe layout, the catalog's identity policy and that every
dependency name a recipe declares resolves to a package.

A name in a recipe's dependency block (`nativeBuildDeps:`, `buildDeps:`,
`runtimeDeps:`, any other `...Deps:` block, and `uses:`), under every
platform condition or variant arm, resolves when one of these provides it:

* a source recipe of this catalog, by its selector (`packages/source/<name>`);
  a recipe's private `...Source` identity is not a package name;
* an interface of this catalog (`packages/interfaces/*/repro.nim`) or the
  package a provisioning contribution targets (`provisioningFor "<name>"` in
  `packages/contributions/*/repro.nim`);
* a package of reprobuild's standard library
  (`libs/repro_dsl_stdlib/src/repro_dsl_stdlib/`), or a library name the
  engine's from-source resolver maps to a recipe of this catalog
  (`FromSourceRecipeAliases`, `libudev` -> `systemd`), both read from the
  engine checkout config.nims compiles against: `$REPROBUILD_SRC`, else
  `../reprobuild`.

A `nimble:` name is resolved by the Nimble package index, which this check
does not read. An entry that is not a string literal fails: the check reads
recipes as text and does not skip what it cannot read.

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
# An entry: a selector string, optionally bound to a Nim name
# (`"nim >=2.2 <3.0" as nim2`).
SELECTOR = re.compile(
    r'^"(?P<selector>[^"\\]*)"(?:[ \t]+as[ \t]+[A-Za-z_][A-Za-z0-9_]*)?[ \t]*(?:#.*)?$')
# The package a selector names: its text up to the version range, cut where
# reprobuild's from-source resolver cuts it (`m9r14fStripConstraint`).
SELECTOR_NAME = re.compile(r"[^\s<>=~^]*")
NAMESPACES = {"nimble"}
# Lines that shape a block without declaring anything: platform conditions
# (`when not defined(windows):`), variant arms (`case`, `of`, `if`, `elif`,
# `else`) and an empty block's `discard`. The entries of every arm are read.
STRUCTURE = re.compile(
    r"^(?:(?:when|if|elif|of)\b.*:|case\b.*|else[ \t]*:|discard)[ \t]*(?:#.*)?$")
STDLIB = Path("libs") / "repro_dsl_stdlib" / "src" / "repro_dsl_stdlib"
RECIPE_ALIASES = Path("libs") / "repro_tool_profiles" / "src" / "repro_tool_profiles.nim"
ALIAS_TABLE = re.compile(
    r"^const FromSourceRecipeAliases\*\s*=\s*\[(?P<items>.*?)^\]", re.MULTILINE | re.DOTALL)
ALIAS = re.compile(r'dependency:\s*"(?P<dependency>[^"]+)",\s*recipe:\s*"(?P<recipe>[^"]+)"')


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


def catalog_packages(root: Path, selectors: set[str]) -> set[str]:
    """The package names this catalog provides: its source recipes'
    `selectors`, its interfaces and the targets of its provisioning
    contributions."""
    names = set(selectors)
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


def engine_packages(engine: Path, recipes: set[str]) -> tuple[set[str], set[str]] | None:
    """The names reprobuild provides, or None without a checkout to read them
    from: its standard library's packages, and the library names its
    from-source resolver maps to one of `recipes`. That resolver matches an
    alias ignoring case, so those come lowercased."""
    stdlib = engine / STDLIB
    if not stdlib.is_dir():
        return None
    packages = set()
    for path in sorted(stdlib.rglob("*.nim")):
        packages |= declared_packages(path)
    source = engine / RECIPE_ALIASES
    table = (ALIAS_TABLE.search(source.read_text(encoding="utf-8-sig"))
             if source.is_file() else None)
    aliases = {alias["dependency"].lower() for alias in ALIAS.finditer(table["items"])
               if alias["recipe"] in recipes} if table else set()
    return packages, aliases


def check_dependencies(root: Path, recipes: list[Path]) -> list[str]:
    selectors = {recipe.name for recipe in recipes if (recipe / "repro.nim").is_file()}
    provided = catalog_packages(root, selectors)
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
            if selector is None:
                failures.append(
                    f"{where} entry is not a string literal; this check reads "
                    f"dependency names as text, so write the selector out "
                    f"(\"zlib >=1.2\")")
                continue
            name = SELECTOR_NAME.match(selector)[0]
            namespace, _, _ = name.rpartition(":")
            if not name:
                failures.append(f"{where} selector {selector!r} names no package")
            elif namespace and namespace not in NAMESPACES:
                failures.append(
                    f"{where} names '{name}' in namespace '{namespace}', which "
                    f"reprobuild does not know")
            elif not namespace and name not in provided:
                outside.append((where, name))
    if outside:
        engine = engine_checkout()
        known = engine_packages(engine, selectors)
        if known is None:
            failures.append(
                f"no reprobuild checkout at {engine}: {len(outside)} dependency "
                f"names that no catalog package provides cannot be resolved "
                f"against its standard library; set REPROBUILD_SRC to the engine "
                f"checkout")
        else:
            stdlib, aliases = known
            failures += [
                f"{where} names '{name}', which no catalog recipe, interface or "
                f"contribution and no reprobuild stdlib package provides"
                for where, name in outside
                if name not in stdlib and name.lower() not in aliases]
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

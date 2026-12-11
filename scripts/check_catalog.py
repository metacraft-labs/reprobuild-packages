"""Check source recipe layout, the catalog's identity policy and that every
dependency name a recipe declares resolves to a package.

Every selector in the dependency blocks of a source recipe or an interface
(`uses:`, `buildDeps:`, `nativeBuildDeps:`, `runtimeDeps:`), under every
`when` branch, variant arm and named block, names a package: its first word,
as reprobuild reads it. That name resolves when one of these provides it:

* a source recipe of this catalog (`packages/source/<name>/repro.nim`); a
  recipe's private `...Source` identity is not a package name;
* an interface of this catalog (`packages/interfaces/<name>/repro.nim`
  declaring package `<name>`); a provisioning contribution adds realizations
  to a name defined elsewhere and defines none itself;
* a package of reprobuild's standard library
  (`libs/repro_dsl_stdlib/src/repro_dsl_stdlib/`), or a library name the
  engine's from-source resolver maps to a recipe of this catalog
  (`FromSourceRecipeAliases`, such as `libudev` -> `systemd`), both read from
  the engine checkout config.nims compiles against: `$REPROBUILD_SRC`, else
  `../reprobuild`.

A `nimble:` name is left to the Nimble package index; any other namespace
fails, as reprobuild refuses it. An entry that is not a string literal fails
too: this check reads recipes as text and does not skip what it cannot read.

Without this check a recipe that depends on a name nothing provides passes
until a build needs that name.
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
# A package's dependency blocks, by section head as the DSL compares it:
# ignoring case and underscores. `dslDeps:` and the like are not among them.
DEPENDENCY_HEADS = {"uses", "builddeps", "nativebuilddeps", "runtimedeps"}
HEAD = re.compile(
    r"^(?P<indent>[ \t]*)(?P<head>[A-Za-z][A-Za-z0-9_]*)(?P<rest>[ \t]*[:(].*|[ \t]+[^\s=.].*)$")
STRING = re.compile(r'"""(?P<triple>.*?)"""|r?"(?P<plain>[^"\\]*)"')
# Lines that shape a block without declaring anything: `when` branches,
# variant gates (`if`/`else`, `case`/`of`), named blocks (`linux:`) and an
# empty block's `discard`. The entries under every arm are read.
STRUCTURE = re.compile(
    r"^(?:(?:when|elif|if|of)\b.*:|case\b.*|else[ \t]*:|[A-Za-z_][A-Za-z0-9_]*[ \t]*:|discard)"
    r"[ \t]*(?:#.*)?$")
NAMESPACES = ("nimble",)
STDLIB = Path("libs") / "repro_dsl_stdlib" / "src" / "repro_dsl_stdlib"
RECIPE_ALIASES = Path("libs") / "repro_tool_profiles" / "src" / "repro_tool_profiles.nim"
ALIAS_TABLE = re.compile(
    r"^const FromSourceRecipeAliases\*\s*=\s*\[(?P<items>.*?)^\]", re.MULTILINE | re.DOTALL)
ALIAS = re.compile(r'dependency:\s*"(?P<dependency>[^"]+)",\s*recipe:\s*"(?P<recipe>[^"]+)"')


def string_literals(text: str) -> list[str] | None:
    """The strings of `text` if it is a comma-separated list of string
    literals (`"a", "b"`, a trailing comment allowed), else None."""
    found = []
    rest = text.strip()
    while True:
        literal = STRING.match(rest)
        if not literal:
            return None
        found.append(literal["plain"] if literal["triple"] is None else literal["triple"])
        rest = rest[literal.end():].lstrip()
        if not rest or rest.startswith("#"):
            return found
        if not rest.startswith(","):
            return None
        rest = rest[1:].lstrip()


def dependency_entries(source: str) -> list[tuple[int, str, str | None]]:
    """(line number, block, selector) for every entry of every dependency
    block; the selector is None for an entry that is not a string literal."""
    entries = []
    lines = source.splitlines()
    index = 0
    while index < len(lines):
        number = index + 1
        head = HEAD.match(lines[index])
        index += 1
        if not head or head["head"].replace("_", "").lower() not in DEPENDENCY_HEADS:
            continue
        kind = head["head"]
        # `runtimeDeps: "a"` or `runtimeDeps "a", "b"`; otherwise a block.
        inline = head["rest"].strip().removeprefix(":").strip()
        if inline and not inline.startswith("#"):
            selectors = string_literals(inline)
            entries += ([(number, kind, selector) for selector in selectors]
                        if selectors is not None else [(number, kind, None)])
            continue
        indent = len(head["indent"].expandtabs())
        while index < len(lines):
            line = lines[index].expandtabs()
            entry = line.strip()
            if entry and not entry.startswith("#"):
                if len(line) - len(line.lstrip()) <= indent:
                    break
                if not STRUCTURE.match(entry):
                    selectors = string_literals(entry)
                    entries += ([(index + 1, kind, selector) for selector in selectors]
                                if selectors is not None else [(index + 1, kind, None)])
            index += 1
    return entries


def namespace_defect(name: str) -> str:
    """Why reprobuild refuses `name` as a namespaced package name, mirroring
    its `splitNamespace`, or "" for a plain or well-formed namespaced name."""
    namespace, colon, package = name.partition(":")
    if not colon:
        return ""
    if not namespace:
        return f"'{name}' has an empty namespace before `:`"
    if not package:
        return f"'{name}' names no package after `{namespace}:`"
    if ":" in package:
        return (f"'{name}' has more than one `:`; a selector is "
                f"`<namespace>:<name>` or a plain name")
    if namespace not in NAMESPACES:
        return (f"'{name}' names the namespace `{namespace}:`, which no ecosystem "
                f"defines (known: {', '.join(NAMESPACES)})")
    return ""


def declared_packages(path: Path) -> set[str]:
    text = path.read_text(encoding="utf-8-sig")
    return {next(name for name in match.groups() if name)
            for match in PROVIDED_PACKAGE.finditer(text)}


def interface_packages(root: Path) -> set[str]:
    """The interfaces of the catalog whose `root` is `packages/source`: each
    directory under `packages/interfaces` that declares its own name."""
    return {path.parent.name
            for path in sorted((root.parent / "interfaces").glob("*/repro.nim"))
            if path.parent.name in declared_packages(path)}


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
    provided = selectors | interface_packages(root)
    # Source recipes by selector, as the other checks name them; interfaces
    # by their directory under the catalog.
    definitions = [(recipe.name, recipe / "repro.nim") for recipe in recipes]
    definitions += [(f"interfaces/{path.parent.name}", path)
                    for path in sorted((root.parent / "interfaces").glob("*/repro.nim"))]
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
                    f"{where}: entry is not a string literal; this check reads "
                    f"dependency names as text, so spell the selector out "
                    f"(\"zlib >=1.2\")")
                continue
            words = selector.split()
            if not words:
                failures.append(f'{where}: "{selector}" names no package')
            elif defect := namespace_defect(words[0]):
                failures.append(f"{where}: {defect}")
            elif ":" not in words[0] and words[0] not in provided:
                outside.append((where, selector, words[0]))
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
                f'{where}: "{selector}" names `{name}`, which no package provides: '
                f"no recipe or interface of this catalog and no package of "
                f"reprobuild's standard library declares it"
                for where, selector, name in outside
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

"""Check source recipe layout, the catalog's identity policy and Nix-arm versions."""

import argparse
import datetime
import os
from pathlib import Path
import re
import sys
from typing import NamedTuple


PACKAGE = re.compile(r"^package\s+([A-Za-z0-9_`-]+):", re.MULTILINE)
PROVIDER_DEP = re.compile(r'^\s*"pkgconf(?:\s|")', re.MULTILINE)

REPO = Path(__file__).resolve().parents[1]
NIX_ARM_VERSIONS = REPO / "tools" / "nix-arm-versions.tsv"
NIX_ARM_FIELDS = ("package", "attribute", "nixpkgs-rev", "version", "accepted", "skew")
NIX_ARM_HEADER = "# " + "\t".join(NIX_ARM_FIELDS)
NO_SKEW = "-"

# A top-level `package` header opens a block; every `nixPackage` arm below it,
# up to the next one, realizes that package. A name is bare, backticked (which
# allows dots: `mkfs.ext4`) or quoted ("7zip").
PACKAGE_LINE = re.compile(r"^package\b.*$", re.MULTILINE)
PACKAGE_HEADER = re.compile(
    r'^package\s+(`[^`\n]+`|"[^"\n]+"|[A-Za-z0-9_-]+)\s*:\s*(?:#.*)?$', re.MULTILINE)
NIXPKGS_ARM = re.compile(r'^([ \t]*)nixPackage\s+"nixpkgs#([^"]+)"', re.MULTILINE)
NIXPKGS_STRING = re.compile(r'"nixpkgs#')
ARM_REV = re.compile(r'\bnixpkgsRev\s*=\s*(?:(CanonicalNixpkgsRev)\b|"([^"]*)")')
ARM_NAR_HASH = re.compile(
    r'\bnixpkgsNarHash\s*=\s*(?:(CanonicalNixpkgsNarHash)\b|"([^"]*)")')
PIN_REV = re.compile(r'^\s*CanonicalNixpkgsRev\*?\s*=\s*"([0-9a-f]{40})"', re.MULTILINE)
PIN_NAR_HASH = re.compile(
    r'^\s*CanonicalNixpkgsNarHash\*?\s*=\s*"([^"]+)"', re.MULTILINE)
VERSION_KEY = re.compile(r'^    "([^"]+)":\s*$')
REV_FORMAT = re.compile(r"^[0-9a-f]{40}$")
VERSION_FORMAT = re.compile(r"^[0-9A-Za-z][0-9A-Za-z.+_~-]*$")
# A declared skew is acceptable only once the releases between the two
# versions have been checked for security fixes; the reason says when.
ADVISORY_NOTE = re.compile(r"^advisories checked (\d{4}-\d{2}-\d{2}): \S.*\S$")
# Or, for the packages named here only, the skew is tracked as a reprobuild-pm
# issue, named by its file; the issue's deletion (its closing) ends the waiver.
TRACKED_NOTE = re.compile(
    r"^tracked: reprobuild-pm issue ((\d{4}-\d{2}-\d{2})-[a-z0-9]+(?:-[a-z0-9]+)*\.md)$")
TRACKED_PACKAGES = frozenset({"python3", "rsync"})
# Nix reads a digit run with string2Int<int>: one that overflows is a string.
NIX_INT_MAX = 2**31 - 1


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
    return len(recipes), failures


# ---------------------------------------------------------------------------
# Nix-arm version skew
#
# A package realized both by a `nixpkgs#` arm of its interface and by a source
# recipe here must not get an OLDER release through Nix than the recipe
# builds, unless that skew is declared. Which release a `nixpkgs#` attribute
# is at the pinned nixpkgs is not in the recipe text, so
# tools/nix-arm-versions.tsv records it, one row per (package, attribute): the
# nixpkgs revision it was read at, the version, and for a declared skew the
# pair of versions the declaration accepted (`<nix>..<source>`) and its
# reason: "advisories checked YYYY-MM-DD: <what was found>", or, for the
# packages in TRACKED_PACKAGES only, "tracked: reprobuild-pm issue
# YYYY-MM-DD-<slug>.md". A declaration holds only for the pair it names: when
# either version moves the row fails until it is revisited.
#
# A tracked issue must exist under the issues/ directory of a reprobuild-pm
# checkout ($REPROBUILD_PM_DIR, or the ../reprobuild-pm sibling); a deleted
# (closed) issue fails its row. reprobuild-pm is private, so a checkout may be
# absent (CI): then only the issue name's form is checked, and the check
# prints "tracked rows UNVERIFIED (no reprobuild-pm checkout): <packages>"
# without failing. Set REPROBUILD_PM_DIR when the checkout lives elsewhere.
# This check
# reads only text, so it runs offline; scripts/nix_arm_versions.py evaluates
# nixpkgs to verify or rewrite the recorded versions.
# ---------------------------------------------------------------------------


class ArmRow(NamedTuple):
    rev: str
    version: str
    accepted: str
    skew: str
    line: int


def _is_nix_number(component: str) -> bool:
    return component.isdigit() and int(component) <= NIX_INT_MAX


def _version_components(version: str) -> list[str]:
    """Split a version the way Nix's `builtins.compareVersions` does."""
    components = []
    index = 0
    while index < len(version):
        if version[index] in ".-":
            index += 1
            continue
        start = index
        if version[index].isdigit():
            while index < len(version) and version[index].isdigit():
                index += 1
        else:
            while (index < len(version) and not version[index].isdigit()
                   and version[index] not in ".-"):
                index += 1
        components.append(version[start:index])
    return components


def _component_less(left: str, right: str) -> bool:
    left_number, right_number = _is_nix_number(left), _is_nix_number(right)
    if left_number and right_number:
        return int(left) < int(right)
    if left == "" and right_number:
        return True
    if left == "pre" and right != "pre":
        return True
    if right == "pre":
        return False
    if right_number:
        return True
    if left_number:
        return False
    return left < right


def compare_versions(left: str, right: str) -> int:
    """Return -1, 0 or 1, ordering versions as Nix's `compareVersions` does.

    nixpkgs orders its own versions this way (`5.3p3`, `4.1.2-unstable-...`),
    so a skew is judged by the same rule nixpkgs uses for upgrades. That
    includes Nix's reading of a digit run too large for a C `int`
    (above 2^31-1) as a string, not a number.
    """
    left_parts, right_parts = _version_components(left), _version_components(right)
    for index in range(max(len(left_parts), len(right_parts))):
        a = left_parts[index] if index < len(left_parts) else ""
        b = right_parts[index] if index < len(right_parts) else ""
        if _component_less(a, b):
            return -1
        if _component_less(b, a):
            return 1
    return 0


def source_versions(source: str) -> tuple[list[str], list[str]]:
    """The release keys of a recipe's `versions:` block, and lines it cannot read.

    Inside the block a line is blank, a `#` comment, a `"<version>":` key at
    four spaces, or a deeper-indented field of the key above it.
    """
    versions, unreadable = [], []
    inside = False
    for line in source.splitlines():
        if line == "  versions:":
            inside = True
            continue
        if not inside:
            continue
        stripped = line.strip()
        indent = len(line) - len(line.lstrip())
        if stripped and indent <= 2:
            break
        if not stripped or stripped.startswith("#"):
            continue
        match = VERSION_KEY.match(line)
        if match:
            if not VERSION_FORMAT.match(match[1]) or match[1][0] in "vV":
                unreadable.append(f"version key {match[1]!r} is not a bare release "
                                  "(no leading v, no spaces)")
            else:
                versions.append(match[1])
        elif indent < 6 or not versions and not unreadable:
            unreadable.append(f"cannot read {stripped!r}")
    return versions, unreadable


def canonical_pin(stdlib: Path) -> tuple[str, str]:
    """The catalog's canonical nixpkgs revision and NAR hash."""
    pin_file = stdlib / "nixpkgs_pin.nim"
    if not pin_file.is_file():
        raise ValueError(f"{pin_file}: missing; the canonical nixpkgs pin is read from it")
    text = pin_file.read_text(encoding="utf-8")
    rev, nar_hash = PIN_REV.search(text), PIN_NAR_HASH.search(text)
    if not rev or not nar_hash:
        raise ValueError(f"{pin_file}: CanonicalNixpkgsRev/NarHash not found")
    return rev[1], nar_hash[1]


def _arm_statement(text: str, match: re.Match) -> str:
    """The `nixPackage` statement: its line and the deeper-indented ones after."""
    indent = len(match[1].expandtabs())
    end = text.find("\n", match.end())
    if end < 0:
        return text[match.start():]
    lines = [text[match.start():end]]
    for line in text[end + 1:].splitlines():
        if not line.strip() or len(line) - len(line.lstrip()) <= indent:
            break
        lines.append(line)
    return "\n".join(lines)


def _display(path: Path, bases: list[Path]) -> str:
    for base in bases:
        try:
            return path.relative_to(base).as_posix()
        except ValueError:
            continue
    return str(path)


def _code_offsets(text: str, pattern: re.Pattern) -> list[int]:
    """Offsets of `pattern` outside `#` comments (strings hold no `#` here)."""
    found = []
    for match in pattern.finditer(text):
        line_start = text.rfind("\n", 0, match.start()) + 1
        before = text[line_start:match.start()]
        if "#" not in before.replace('"nixpkgs#', ""):
            found.append(match.start())
    return found


def nixpkgs_arms(
    files: list[Path], pin: tuple[str, str], bases: list[Path] = ()
) -> tuple[dict, list[str]]:
    """Every `nixpkgs#` arm in `files`: package -> {attribute: (rev, narHash, where)}.

    A `package` line or a `"nixpkgs#` string this parser does not understand
    fails, so an arm written in a form it cannot see is never skipped.
    """
    arms: dict[str, dict[str, tuple[str, str, str]]] = {}
    failures = []
    for path in files:
        text = path.read_text(encoding="utf-8-sig")
        shown = _display(path, list(bases))

        def where_at(offset):
            return f"{shown}:{text.count(chr(10), 0, offset) + 1}"

        headers = list(PACKAGE_HEADER.finditer(text))
        header_starts = {header.start() for header in headers}
        for line in PACKAGE_LINE.finditer(text):
            if line.start() not in header_starts:
                failures.append(
                    f"{where_at(line.start())}: cannot read the package header "
                    f"{line[0].strip()!r}")
        matches = list(NIXPKGS_ARM.finditer(text))
        consumed = {match.start() + match[0].index('"nixpkgs#') for match in matches}
        for offset in _code_offsets(text, NIXPKGS_STRING):
            if offset not in consumed:
                failures.append(
                    f"{where_at(offset)}: a nixpkgs# selector outside the "
                    'one form this check reads (nixPackage "nixpkgs#<attr>", ...)')
        for match in matches:
            owners = [h for h in headers if h.start() < match.start()]
            where = where_at(match.start())
            if not owners:
                failures.append(f"{where}: nixPackage arm outside a package block")
                continue
            package = owners[-1][1].strip('`"')
            statement = _arm_statement(text, match)
            rev, nar_hash = ARM_REV.search(statement), ARM_NAR_HASH.search(statement)
            if not rev:
                failures.append(
                    f"{where}: {package}'s nixpkgs#{match[2]} arm pins no nixpkgsRev, "
                    "so the release it provides is not fixed")
                continue
            arm_rev = pin[0] if rev[1] else rev[2]
            arm_hash = pin[1] if nar_hash and nar_hash[1] else (nar_hash[2] if nar_hash else "")
            previous = arms.setdefault(package, {}).get(match[2])
            if previous and previous[0] != arm_rev:
                failures.append(
                    f"{where}: {package}'s nixpkgs#{match[2]} arm pins {arm_rev}, "
                    f"another arm of it pins {previous[0]} ({previous[2]})")
                continue
            arms[package].setdefault(match[2], (arm_rev, arm_hash, where))
    return arms, failures


def interface_files(interfaces: Path, stdlib: Path) -> list[Path]:
    files = sorted(
        path for path in interfaces.rglob("*.nim")
        if path.relative_to(interfaces).parts[0] != "source"
    ) if interfaces.is_dir() else []
    packages = stdlib / "packages"
    if packages.is_dir():
        files += sorted(packages.rglob("*.nim"))
    return files


def default_reprobuild_pm() -> Path:
    return Path(os.environ.get("REPROBUILD_PM_DIR") or str(REPO.parent / "reprobuild-pm"))


def advisory_note_problem(
    package: str, skew: str, today: datetime.date, reprobuild_pm: Path | None = None
) -> str:
    """Why a declared skew's reason is neither an advisory note nor a tracked
    issue this package may use, or "". With no reprobuild-pm checkout a
    tracked issue's existence is not checked."""
    tracked = TRACKED_NOTE.match(skew)
    match = tracked or ADVISORY_NOTE.match(skew)
    if not match:
        return ("a declared skew must read 'advisories checked YYYY-MM-DD: <what was "
                "found>' or 'tracked: reprobuild-pm issue YYYY-MM-DD-<slug>.md', "
                f"got {skew!r}")
    if tracked and package not in TRACKED_PACKAGES:
        return (f"only {', '.join(sorted(TRACKED_PACKAGES))} may declare a tracked "
                "issue; declare this skew with an advisory note")
    date = match[2] if tracked else match[1]
    try:
        checked = datetime.date.fromisoformat(date)
    except ValueError:
        return f"{date!r} is not a date"
    if checked > today:
        return f"{date} is in the future"
    issues = reprobuild_pm / "issues" if reprobuild_pm else None
    if tracked and issues and issues.is_dir():
        if not any(path.is_file() for path in issues.rglob(tracked[1])):
            return f"issue {tracked[1]} is not under {issues} (closed?); revisit the row"
    return ""


def read_nix_arm_versions(
    path: Path, today: datetime.date | None = None, check_notes: bool = True,
    reprobuild_pm: Path | None = None,
) -> tuple[dict, list[str]]:
    """The recorded rows: (package, attribute) -> ArmRow.

    A row whose declared skew lacks a valid advisory note is still recorded
    (it parsed); the note is reported as a failure unless `check_notes` is off.
    """
    if not path.is_file():
        return {}, [f"{path}: missing"]
    today = today or datetime.date.today()
    rows: dict[tuple[str, str], ArmRow] = {}
    failures = []
    header_seen = False
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        where = f"{path.name}:{number}"
        if line == NIX_ARM_HEADER:
            header_seen = True
            continue
        if not line.strip() or line.startswith("#"):
            continue
        if not header_seen:
            failures.append(f"{where}: row before the header line {NIX_ARM_HEADER!r}")
            continue
        fields = line.split("\t")
        if len(fields) != len(NIX_ARM_FIELDS):
            failures.append(
                f"{where}: expected {len(NIX_ARM_FIELDS)} tab-separated fields "
                f"({', '.join(NIX_ARM_FIELDS)}), got {len(fields)}")
            continue
        package, attribute, rev, version, accepted, skew = fields
        if any(field != field.strip() or not field for field in fields):
            failures.append(f"{where}: empty field or surrounding whitespace")
            continue
        if not REV_FORMAT.match(rev):
            failures.append(f"{where}: nixpkgs-rev {rev!r} is not a 40-hex commit")
            continue
        if not VERSION_FORMAT.match(version):
            failures.append(f"{where}: version {version!r} is not a version")
            continue
        if (skew == NO_SKEW) != (accepted == NO_SKEW):
            failures.append(
                f"{where}: accepted and skew go together: both {NO_SKEW}, or the "
                "versions the declaration accepted and its note")
            continue
        if accepted != NO_SKEW and not all(
                VERSION_FORMAT.match(part) for part in accepted.split("..", 1)
        ) or accepted != NO_SKEW and ".." not in accepted:
            failures.append(
                f"{where}: accepted {accepted!r} is not '<nix version>..<source version>'")
            continue
        problem = (advisory_note_problem(package, skew, today, reprobuild_pm)
                   if skew != NO_SKEW else "")
        if problem and check_notes:
            failures.append(f"{where}: {package} {attribute}: {problem}")
        if (package, attribute) in rows:
            failures.append(
                f"{where}: duplicate row for {package} {attribute} "
                f"(first at line {rows[(package, attribute)].line})")
            continue
        rows[(package, attribute)] = ArmRow(rev, version, accepted, skew, number)
    if not header_seen:
        failures.append(f"{path.name}: the header line {NIX_ARM_HEADER!r} is required verbatim")
    return rows, failures


def source_recipe_versions(root: Path) -> dict[str, tuple[list[str], list[str]]]:
    result = {}
    if root.is_dir():
        for recipe in sorted(root.iterdir()):
            definition = recipe / "repro.nim"
            if recipe.is_dir() and definition.is_file():
                result[recipe.name] = source_versions(
                    definition.read_text(encoding="utf-8-sig"))
    return result


def newest_version(versions: list[str]) -> str:
    newest = versions[0]
    for candidate in versions[1:]:
        if compare_versions(candidate, newest) > 0:
            newest = candidate
    return newest


def expected_arms(sources: dict, arms: dict) -> dict:
    return {
        (package, attribute): arm
        for package, attributes in arms.items() if package in sources
        for attribute, arm in attributes.items()
    }


def check_nix_arm_versions(
    root: Path, interfaces: Path, stdlib: Path, table: Path,
    today: datetime.date | None = None, reprobuild_pm: Path | None = None,
    notices: list[str] | None = None,
) -> tuple[int, list[str]]:
    """Fail when a package's Nix arm is older than its source recipe, undeclared.

    Lines that do not fail the check but say what it could not verify are
    appended to `notices`.
    """
    try:
        pin = canonical_pin(stdlib)
    except ValueError as error:
        return 0, [str(error)]
    sources = source_recipe_versions(root)
    arms, failures = nixpkgs_arms(
        interface_files(interfaces, stdlib), pin, [interfaces.parent, stdlib.parent])
    rows, row_failures = read_nix_arm_versions(table, today, reprobuild_pm=reprobuild_pm)
    failures += row_failures
    tracked = sorted(key[0] for key, row in rows.items() if TRACKED_NOTE.match(row.skew))
    if tracked and not (reprobuild_pm and (reprobuild_pm / "issues").is_dir()) \
            and notices is not None:
        notices.append(
            "tracked rows UNVERIFIED (no reprobuild-pm checkout): " + ", ".join(tracked))
    expected = expected_arms(sources, arms)
    regenerate = "(scripts/nix_arm_versions.py --write)"
    for key, (rev, _hash, where) in sorted(expected.items()):
        package, attribute = key
        if key not in rows:
            failures.append(
                f"{package}: nixpkgs#{attribute} ({where}) has no row in "
                f"{table.name}; record the version it provides {regenerate}")
            continue
        row = rows[key]
        if row.rev != rev:
            failures.append(
                f"{table.name}:{row.line}: {package} {attribute} was read at nixpkgs "
                f"{row.rev}, the arm pins {rev} ({where}, read from the reprobuild "
                f"checkout at {stdlib}, which must sit at the revision repro.lock "
                f"pins); if it does, re-read the versions {regenerate}")
            continue
        built, unreadable = sources[package]
        if unreadable:
            failures.extend(
                f"packages/source/{package}: versions: {problem}" for problem in unreadable)
            continue
        if not built:
            failures.append(
                f"{package}: the source recipe declares no release in versions:, "
                "so its Nix arm cannot be compared with it")
            continue
        newest = newest_version(built)
        older = compare_versions(row.version, newest) < 0
        if older and row.skew == NO_SKEW:
            failures.append(
                f"{package}: its Nix arm nixpkgs#{attribute} provides {row.version}, older "
                f"than the {newest} packages/source/{package} builds; bring the two "
                "together, or check the advisories between them and declare the skew "
                f"in {table.name}:{row.line}")
        elif not older and row.skew != NO_SKEW:
            failures.append(
                f"{table.name}:{row.line}: {package} declares a skew, but its Nix arm "
                f"provides {row.version} and the source recipe builds {newest}; "
                f"write {NO_SKEW} for accepted and skew")
        elif older and row.accepted != f"{row.version}..{newest}":
            failures.append(
                f"{table.name}:{row.line}: {package}'s declared skew accepted "
                f"{row.accepted}, but the Nix arm provides {row.version} and the recipe "
                f"builds {newest}; revisit the declaration for "
                f"{row.version}..{newest}")
    for key in sorted(set(rows) - set(expected)):
        package, attribute = key
        failures.append(
            f"{table.name}:{rows[key].line}: {package} {attribute} matches no nixpkgs# "
            "arm of a package with a source recipe; remove the row")
    return len(expected), failures


def default_stdlib() -> Path:
    reprobuild = os.environ.get("REPROBUILD_SRC") or str(REPO.parent / "reprobuild")
    return Path(reprobuild) / "libs" / "repro_dsl_stdlib" / "src" / "repro_dsl_stdlib"


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=REPO / "packages" / "source")
    parser.add_argument(
        "--interfaces", type=Path, default=REPO / "packages",
        help="tree whose .nim files declare package interfaces (source/ is skipped)")
    parser.add_argument(
        "--stdlib", type=Path, default=None,
        help="reprobuild's repro_dsl_stdlib source directory "
             "(default: $REPROBUILD_SRC or the ../reprobuild sibling)")
    parser.add_argument("--nix-arm-versions", type=Path, default=NIX_ARM_VERSIONS)
    parser.add_argument(
        "--reprobuild-pm", type=Path, default=None,
        help="reprobuild-pm checkout whose issues/ a tracked skew must name "
             "(default: $REPROBUILD_PM_DIR or the ../reprobuild-pm sibling; when "
             "absent, only the issue name's form is checked, with a notice)")
    arguments = parser.parse_args(argv)
    count, failures = check_catalog(arguments.root)
    notices: list[str] = []
    arm_count, arm_failures = check_nix_arm_versions(
        arguments.root, arguments.interfaces, arguments.stdlib or default_stdlib(),
        arguments.nix_arm_versions,
        reprobuild_pm=arguments.reprobuild_pm or default_reprobuild_pm(),
        notices=notices)
    failures += arm_failures
    for notice in notices:
        print(notice, file=sys.stderr)
    if failures:
        for failure in failures:
            print(failure, file=sys.stderr)
        return 1
    print(f"Validated {count} source recipes with private implementation identities.")
    print(f"Validated {arm_count} Nix arms against their source recipes' versions.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

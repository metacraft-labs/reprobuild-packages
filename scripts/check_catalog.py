"""Check source recipe layout, the catalog's existing identity policy, and
that Python launchers keep the working directory off sys.path."""

import argparse
from pathlib import Path
import re
import sys


PACKAGE = re.compile(r"^package\s+([A-Za-z0-9_`-]+):", re.MULTILINE)
PROVIDER_DEP = re.compile(r'^\s*"pkgconf(?:\s|")', re.MULTILINE)


# Python launchers
# ----------------
#
# A launcher is a script a recipe installs to start Python. When its
# interpreter runs `-c CODE`, `-m MODULE` or `-` (the program on stdin),
# Python puts the directory the launcher was started from first on
# sys.path, ahead of the standard library and the package's own modules, so
# a `random.py` or `tempfile.py` planted there runs in the launcher's place.
# `-P`, or a non-empty PYTHONSAFEPATH, leaves it out (`-I` implies `-P`).
# Both arrived in Python 3.11; an older interpreter refuses `-P` but
# silently ignores the variable. So a launcher must show `-P`, `-I` or
# PYTHONSAFEPATH where it starts Python, and unless it uses `-I` (safe since
# 3.4, but it also ignores PYTHONPATH) its recipe must require python3
# >=3.11 wherever it names python3. An interpreter named by absolute path is
# the host's, which no recipe can floor, so it must take the flag rather
# than the variable.
#
# The check reads the recipe's Nim source: string literals joined with `&`
# (across lines too) form one text, so a launcher written as printf's
# format string or built by a Nim function is read whole. A launcher is the
# text from a `#!` line to the end of the string that holds it, or any
# Python started with `exec` or passed the launcher's own arguments (`$@`).
# A `python3 -c` in a build step runs once, from the build's own
# directories, and is not a launcher. Shell scripts shipped in a recipe
# directory are read as launchers whole.

SAFE_PATH_FLOOR = (3, 11)
FLOOR_TEXT = 'python3 >=3.11'
UNKNOWN = "\x00"  # stands for a value the source computes (`& module &`)

_ESCAPES = {
    "n": "\n", "l": "\n", "r": "\r", "c": "\r", "t": "\t", "f": "\f",
    "v": "\v", "a": "\a", "b": "\b", "e": "\x1b", "\\": "\\", '"': '"',
    "'": "'",
}
_CHAR_LITERAL = re.compile(r"'(?:\\(?:x[0-9A-Fa-f]{2}|\d+|.)|[^\\'\n])'")
_CONTINUES = re.compile(r"(?:[&,=+(\[{]|\band|\bor)\s*$")
_INTERPRETER = re.compile(
    r"(?<![\w.$}{/-])"
    r"(?P<interpreter>(?:[\w${}.+-]*/)*python(?:3(?:\.\d+)?)?"
    r"|\$\{?\w*(?i:python)\w*\}?)"
    r"(?![\w.-])")
_SEPARATOR = re.compile(r"[\n;&|(`]")
_SAFE_VALUE = r"""(?:"[^"\s]+"|'[^'\s]+'|[^\s"';&|]+)"""
_SAFE_ASSIGNMENT = re.compile(r"(?:^|\s)PYTHONSAFEPATH=" + _SAFE_VALUE)
_SAFE_EXPORT = re.compile(
    r"(?:^|[\s;])export\s+(?:[^\n;]*?\s)?PYTHONSAFEPATH=" + _SAFE_VALUE)
_SAFE_SET = re.compile(r"(?:^|[\s;])PYTHONSAFEPATH=" + _SAFE_VALUE)
_SAFE_EXPORTED = re.compile(
    r"(?:^|[\s;])export\s+(?:[^\n;]*?\s)?PYTHONSAFEPATH(?=[\s;]|$)")
_SHELL_SCRIPT = re.compile(r"#!\s*(?:/\S*/)?(?:env\s+)?(?:ba|da|k|z)?sh\b")
_PYTHON3_SPEC = re.compile(
    r"python3(?:\s+(?P<constraint>(?:[<>=!~^]=?\s*\d+(?:\.\d+)*(?:\.\*)?\s*)+))?")
_LOWER_BOUND = re.compile(r"(?:>=?|(?<![<>!=~])==?|~=|\^)\s*(\d+)(?:\.(\d+))?")


def _lex(source):
    """The string literals of Nim `source` and the code between them:
    ("str", decoded value, line), ("code", text, line) and ("nl", "", line)
    tokens, with comments dropped."""
    tokens = []
    code = []
    i, n, line = 0, len(source), 1

    def flush():
        if code:
            tokens.append(("code", "".join(code), line))
            code.clear()

    while i < n:
        char = source[i]
        if char == "\n":
            flush()
            tokens.append(("nl", "", line))
            line += 1
            i += 1
        elif char == "#":
            flush()
            if source.startswith("#[", i) or source.startswith("##[", i):
                depth = 0
                while i < n:
                    if source.startswith("#[", i):
                        depth += 1
                        i += 2
                    elif source.startswith("]#", i):
                        depth -= 1
                        i += 2
                        if depth == 0:
                            break
                    else:
                        if source[i] == "\n":
                            line += 1
                        i += 1
            else:
                end = source.find("\n", i)
                i = n if end < 0 else end
        elif char == '"':
            previous = source[i - 1] if i else ""
            flush()
            start = line
            if source.startswith('"""', i):
                end = source.find('"""', i + 3)
                end = n if end < 0 else end
                while source.startswith('"', end + 3):
                    end += 1
                value = source[i + 3:end]
                line += value.count("\n")
                i = end + 3
            elif previous.isalnum() or previous == "_":
                # r"..." and generalized raw literals: "" is a quote.
                value, i = [], i + 1
                while i < n and source[i] != "\n":
                    if source[i] == '"':
                        if source.startswith('""', i):
                            value.append('"')
                            i += 2
                            continue
                        break
                    value.append(source[i])
                    i += 1
                value, i = "".join(value), i + 1
            else:
                value, i = [], i + 1
                while i < n and source[i] not in '"\n':
                    if source[i] == "\\" and i + 1 < n:
                        escape = source[i + 1]
                        if escape in _ESCAPES:
                            value.append(_ESCAPES[escape])
                            i += 2
                            continue
                        if escape == "x" and re.match(r"[0-9A-Fa-f]{2}", source[i + 2:i + 4]):
                            value.append(chr(int(source[i + 2:i + 4], 16)))
                            i += 4
                            continue
                        value.append(source[i:i + 2])
                        i += 2
                        continue
                    value.append(source[i])
                    i += 1
                value, i = "".join(value), i + 1
            tokens.append(("str", value, start))
        elif char == "'" and not (i and (source[i - 1].isalnum() or source[i - 1] == "_")):
            match = _CHAR_LITERAL.match(source, i)
            if match:
                code.append(UNKNOWN)
                i = match.end()
            else:
                code.append(char)
                i += 1
        else:
            code.append(char)
            i += 1
    flush()
    return tokens


def _statements(tokens):
    """Group tokens into statements: a line that ends in `&`, `,` or `=`, or
    inside brackets, continues on the next."""
    statement, depth, last = [], 0, None
    for token in tokens:
        kind, value, _ = token
        if kind == "nl":
            continues = depth > 0 or (
                last is not None and last[0] == "code"
                and _CONTINUES.search(last[1]) is not None)
            if not continues:
                if statement:
                    yield statement
                statement, depth = [], 0
            last = None
            continue
        if kind == "code":
            depth += sum(value.count(c) for c in "([{") - sum(value.count(c) for c in ")]}")
        if kind == "str" or value.strip():
            last = token
        statement.append(token)
    if statement:
        yield statement


def _texts(tokens):
    """Each statement's string literals as one text, with the source line
    each part came from. Strings joined by a bare `&` run together; any
    other code between them becomes UNKNOWN."""
    for statement in _statements(tokens):
        parts, between = [], None
        for kind, value, line in statement:
            if kind == "code":
                between = (between or "") + value
                continue
            if parts and (between or "").strip() != "&":
                parts.append((UNKNOWN, line))
            # printf's `\n` starts a new line in the launcher it writes.
            parts.append((value.replace("\\n", "\n"), line))
            between = ""
        if parts:
            yield parts


def _line_of(parts, offset):
    for value, line in parts:
        if offset < len(value):
            return line
        offset -= len(value)
    return parts[-1][1]


def _launcher_regions(text):
    """(start, end) spans of `text` that are launcher scripts: from each `#!`
    to the end of the quoted string or Nim text holding it."""
    regions = []
    for match in re.finditer(r"#!", text):
        start = match.start()
        quote = text[start - 1] if start else ""
        if quote in "'\"":
            end = text.find(quote, start)
            end = len(text) if end < 0 else end
        else:
            end = len(text)
        regions.append((start, end))
    return regions


def _python_mode(rest):
    """Read the interpreter's options from the text after it. Returns
    (mode, flags, shown): mode is "-c", "-m", "-" (stdin), "?" (an option
    the source computes) or None (a script, the caller's arguments, or no
    program); shown is the invocation up to its mode."""
    words = rest.lstrip("'\"").split("\n", 1)[0].split()
    flags, shown, i = set(), [], 0
    while i < len(words):
        word = words[i]
        if word.startswith(UNKNOWN):
            return ("?" if not flags & {"P", "I"} else None), flags, shown + ["..."]
        if word == "-" or word.startswith("<"):
            return "-", flags, shown + ["-"]
        if word in ("--check-hash-based-pycs",):
            shown += words[i:i + 2]
            i += 2
            continue
        if word.startswith("--"):
            shown.append(word)
            i += 1
            continue
        if not word.startswith("-") or len(word) < 2:
            return None, flags, shown
        shown.append(word)
        for position, flag in enumerate(word[1:], 1):
            if flag in "cm":
                if flag == "m" and position == len(word) - 1 and i + 1 < len(words) \
                        and re.fullmatch(r"[\w.]+", words[i + 1]):
                    shown.append(words[i + 1])
                return "-" + flag, flags, shown
            if flag in "XW":
                if position == len(word) - 1:
                    shown += words[i + 1:i + 2]
                    i += 1
                break
            flags.add(flag)
        i += 1
    return None, flags, shown


def _launcher_invocations(text):
    """Each Python start in `text` that belongs to a launcher, as
    (offset, interpreter, mode, flags, shown, safe_env)."""
    regions = _launcher_regions(text)
    for match in _INTERPRETER.finditer(text):
        start = match.start()
        mode, flags, shown = _python_mode(text[match.end():])
        if mode is None:
            continue
        line_start = max(m.end() for m in [*_SEPARATOR.finditer(text, 0, start)]) \
            if _SEPARATOR.search(text, 0, start) else 0
        prefix = text[line_start:start]
        rest = text[match.end():].split("\n", 1)[0]
        region = next((r for r in regions if r[0] <= start < r[1]), None)
        words = {w.strip("'\"") for w in prefix.split()}
        if region is None and "exec" not in words and not re.search(r"\$[@*]", rest):
            continue
        before = text[region[0] if region else 0:start]
        safe_env = bool(
            _SAFE_ASSIGNMENT.search(prefix)
            or _SAFE_EXPORT.search(before)
            or (_SAFE_SET.search(before) and _SAFE_EXPORTED.search(before)))
        yield start, match["interpreter"], mode, flags, shown, safe_env


def _floor(constraint):
    bounds = [(int(major), int(minor or 0)) for major, minor in _LOWER_BOUND.findall(constraint or "")]
    return max(bounds) if bounds else None


def _runtime_lines(source):
    """The source lines inside `runtimeDeps:` blocks."""
    lines = source.splitlines()
    inside = set()
    for index, text in enumerate(lines):
        match = re.match(r"(\s*)runtimeDeps\s*:(.*)$", text)
        if not match:
            continue
        indent = len(match[1])
        if match[2].split("#", 1)[0].strip():
            inside.add(index + 1)
        for following in range(index + 1, len(lines)):
            body = lines[following]
            if body.strip() and not body.lstrip().startswith("#") \
                    and len(body) - len(body.lstrip()) <= indent:
                break
            inside.add(following + 1)
    return inside


def _recipe_files(recipe):
    for path in sorted(recipe.rglob("*")):
        relative = path.relative_to(recipe)
        if not path.is_file() or "vendor" in relative.parts:
            continue
        if path.suffix == ".nim":
            if not path.name.startswith("test_"):
                yield path, relative, "nim"
            continue
        try:
            with path.open(encoding="utf-8") as handle:
                first = handle.readline()
        except (OSError, UnicodeDecodeError):
            continue
        if _SHELL_SCRIPT.match(first):
            yield path, relative, "sh"


def check_python_launchers(recipe):
    """(launchers, failures) for one recipe directory."""
    failures, launchers, specs = [], 0, []
    path_launcher, runtime_spec = False, False
    for path, relative, kind in _recipe_files(recipe):
        source = path.read_text(encoding="utf-8-sig")
        if kind == "nim":
            tokens = _lex(source)
            runtime = _runtime_lines(source)
            for token_kind, value, line in tokens:
                if token_kind == "str" and _PYTHON3_SPEC.fullmatch(value):
                    specs.append((relative, line, value))
                    runtime_spec = runtime_spec or line in runtime
            texts = list(_texts(tokens))
        else:
            texts = [[(text + "\n", number)
                      for number, text in enumerate(source.split("\n"), 1)]]
        for parts in texts:
            text = "".join(value for value, _ in parts)
            for offset, interpreter, mode, flags, shown, safe_env in _launcher_invocations(text):
                launchers += 1
                where = f"{recipe.name}: {relative.as_posix()}:{_line_of(parts, offset)}: "
                command = " ".join([interpreter, *shown])
                host = interpreter.startswith("/")
                # -I has kept the working directory off sys.path since 3.4;
                # -P and PYTHONSAFEPATH need 3.11.
                path_launcher = path_launcher or not (host or "I" in flags)
                if flags & {"P", "I"}:
                    continue
                if safe_env:
                    if host:
                        failures.append(
                            where + f"Python launcher `{command}` relies on PYTHONSAFEPATH, "
                            "which an interpreter older than 3.11 ignores, and no recipe can "
                            "hold the host's interpreter to 3.11; pass -P, which such an "
                            "interpreter refuses")
                elif mode == "?":
                    failures.append(
                        where + f"Python launcher `{command}` takes flags this check cannot "
                        "read; write -P literally after the interpreter")
                else:
                    failures.append(
                        where + f"Python launcher `{command}` puts the working directory "
                        "first on sys.path, so a module planted there runs in its place; "
                        f"run python3 -P (or set PYTHONSAFEPATH=1) and require {FLOOR_TEXT}")
    if path_launcher:
        if not runtime_spec:
            failures.append(
                f'{recipe.name}: a Python launcher needs runtimeDeps "{FLOOR_TEXT}", '
                "the first python3 with -P and PYTHONSAFEPATH")
        for relative, line, value in specs:
            floor = _floor(_PYTHON3_SPEC.fullmatch(value)["constraint"])
            if floor is None or floor < SAFE_PATH_FLOOR:
                failures.append(
                    f'{recipe.name}: {relative.as_posix()}:{line}: "{value}" is below '
                    f"{FLOOR_TEXT}, which the recipe's Python launcher needs for -P "
                    "and PYTHONSAFEPATH")
    return launchers, failures


def _check(root: Path):
    if not root.is_dir():
        return 0, [f"{root}: missing source recipe directory"], 0
    recipes = sorted(
        path for path in root.iterdir() if path.is_dir() and path.name != "scripts"
    )
    failures = []
    launchers = 0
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
        found, launcher_failures = check_python_launchers(recipe)
        launchers += found
        failures.extend(launcher_failures)
    return len(recipes), failures, launchers


def check_catalog(root: Path) -> tuple[int, list[str]]:
    count, failures, _ = _check(root)
    return count, failures


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root", type=Path,
        default=Path(__file__).resolve().parents[1] / "packages" / "source",
    )
    count, failures, launchers = _check(parser.parse_args().root)
    if failures:
        for failure in failures:
            print(failure, file=sys.stderr)
        return 1
    print(f"Validated {count} source recipes with private implementation identities "
          f"and {launchers} Python launchers that keep the working directory off sys.path.")
    return 0


if __name__ == "__main__":
    sys.exit(main())

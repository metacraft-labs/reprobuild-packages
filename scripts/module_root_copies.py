"""Check what a step copies from, and the launchers the catalog installs.

Copies (SEC-755). Several catalog recipes assemble a tree from the module
roots of other recipes. The check works on the shell text the recipes emit,
not on how it is spelled in Nim: each `.nim` file's string literals are
joined the way the `&` operator joins them (with same-file constants
substituted), and the result is read as shell. A copy, link or archive
source (`cp`, `rsync`, `install`, `mv`, `ln`, `ditto`, `tar`, `cpio`, `pax`,
`find -exec`, `xargs`, a Python `shutil` call, a nested `sh -c` script, or
any of these behind `command`, `env`, `exec`, `nice` and the like) and a
search-path element (`PYTHONPATH`, `PERL5LIB`, ...) may hold only text the
step itself wrote: literals, the engine's `$out`, `$extracted` and `$fetch`,
its `$OUT_MIRROR` and `$DEP_<NAME>_ROOT` where an empty value stops the step
(`${NAME:?}`, or `set -u` in force), a path computed in Nim from literal
arguments, and variables the step assigned unconditionally from such text.
Command output, positional parameters, inherited variables, `read`, `eval`,
name references, a changed `IFS` and function bodies are not, nor is `/`
itself (`/.`, `/*`, or a quoted Nim value followed by `/.`, which is `/.`
when the value is empty). A `trap` body is read as a step of its own, and
`alias` is refused. A shell that reads its script from stdin, a
here-document or a file, and a sourced file, cannot be read: a step that
runs one may hold no copy command and no command substitution. The one
exception is the text
`pythonModuleRootCopy` (`packages/source/python_module_root_guard.nim`)
emits from literal arguments: it checks a printed module root against its
command's own prefix before copying. Only the definition in
`packages/source/python_module_root_guard.nim` is trusted; another
definition, or a call through a module qualifier, fails. A few steps are
accepted as they are (`EXEMPT_COPIES`), each by the exact spelling of its
step. Scripts the catalog
installs (a statement that builds a `#!` script) are not build steps and
are left to the rules below.

Roots computed at run time (SEC-763): a directory a script computes from its
own path (`$0`) must stop the script when it comes back empty
(`launcher_root.nim` emits the checked form), and a search path must never
get an empty element.

Launchers (SEC-755, SEC-763): the working directory, and a script's own
directory, stay off the module path of what the catalog installs. The check
fails a launcher line that runs Python (by name, or through a variable
holding it) without `-P` or `-I`, a Python entry script whose `#!` line
passes neither, a step that installs a `.py` file of the package as a
command in bin, sbin or libexec, and a launcher that passes the caller's
search path on with its empty entries (launcher_root.nim `searchPathLines`
drops them). Launchers are read in recipes and in shared helper modules
alike, whether written with `printf`, `echo` or a `cat` here-document, or
as an array of lines joined with procs' lines; a proc's own lines are only
visible here where they are literal, and the helper's users' recipe tests
run the emitted script.

Module-root commands are written with the shared helper
(`pythonModuleRootCommands` in `packages/source/python_module_root.nim`),
not by hand.

What the check does not read: shell kept outside the `.nim` files (a script
a recipe reads with `staticRead`, or one in the repository that a step runs,
such as `scripts/fix-windows-native-makefiles.sh`), Nim values computed in
other files or at run time beyond the forms above.
"""

from __future__ import annotations

from dataclasses import dataclass, field
import hashlib
from pathlib import Path
import re


ROOT_HELPER = "pythonModuleRootCommands"
MODULE_TREE = "share/python-modules"
PLACEHOLDER = "\x00"

RESERVED = frozenset(
    "! { } ( do done then else elif fi if while until esac time".split())
VAR_REF = re.compile(r"\$\{?([A-Za-z_][A-Za-z0-9_]*)")
ASSIGNMENT = re.compile(r"^([A-Za-z_][A-Za-z0-9_]*)=(.*)$", re.DOTALL)


# --------------------------------------------------------------------------
# Nim: from source text to the strings it emits.

@dataclass
class Fragment:
    """One concatenated Nim string expression, with each piece's line."""
    text: str = ""
    pieces: list[tuple[int, int]] = field(default_factory=list)
    name: str = ""
    group: int = 0   # the `[...]` literal it is an element of, if any
    spans: list[tuple[int, int]] = field(default_factory=list)

    def add(self, value: str, line: int) -> None:
        self.pieces.append((len(self.text), line))
        self.text += value

    def line_at(self, offset: int) -> int:
        line = self.pieces[0][1] if self.pieces else 0
        for start, piece_line in self.pieces:
            if start > offset:
                break
            line = piece_line
        return line


_ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"',
            "'": "'", "e": "\x1b", "a": "\a", "b": "\b", "f": "\f",
            "v": "\v", "0": "\0", "l": "\n", "c": "\r"}


def _nim_tokens(source: str):
    """Yields (kind, value, line): STR, IDENT, OP or PUNCT."""
    i, line, n = 0, 1, len(source)
    while i < n:
        c = source[i]
        if c == "\n":
            line += 1
            i += 1
        elif c in " \t\r":
            i += 1
        elif source.startswith("#[", i) or source.startswith("##[", i):
            depth, i = 1, source.index("[", i) + 1
            while i < n and depth:
                if source.startswith("#[", i):
                    depth, i = depth + 1, i + 2
                elif source.startswith("]#", i):
                    depth, i = depth - 1, i + 2
                else:
                    line += source[i] == "\n"
                    i += 1
        elif c == "#":
            while i < n and source[i] != "\n":
                i += 1
        elif source.startswith('"""', i):
            end = source.find('"""', i + 3)
            end = n if end < 0 else end
            while end + 3 < n and source[end + 3] == '"':
                end += 1
            value = source[i + 3:end]
            yield "STR", value, line
            line += value.count("\n")
            i = end + 3
        elif c == '"' or (c in "rR" and source.startswith('"', i + 1)
                          and (i == 0 or not (source[i - 1].isalnum()
                                              or source[i - 1] == "_"))):
            raw = c != '"'
            i += 2 if raw else 1
            value = []
            while i < n and source[i] != "\n":
                ch = source[i]
                if raw:
                    if ch == '"' and source.startswith('""', i):
                        value.append('"')
                        i += 2
                        continue
                    if ch == '"':
                        break
                    value.append(ch)
                    i += 1
                elif ch == "\\" and i + 1 < n:
                    esc = source[i + 1]
                    if esc == "x" and i + 3 < n:
                        value.append(chr(int(source[i + 2:i + 4], 16)))
                        i += 4
                    elif esc.isdigit():
                        j = i + 1
                        while j < n and source[j].isdigit():
                            j += 1
                        value.append(chr(int(source[i + 1:j]) % 256))
                        i = j
                    else:
                        value.append(_ESCAPES.get(esc, esc))
                        i += 2
                elif ch == '"':
                    break
                else:
                    value.append(ch)
                    i += 1
            i += 1
            yield "STR", "".join(value), line
        elif c == "'":
            if i > 0 and source[i - 1].isalnum():
                i += 1  # a numeric literal's type suffix
                continue
            j = i + 1
            if j < n and source[j] == "\\":
                j += 1
            j += 1
            while j < n and source[j] != "'" and source[j] != "\n":
                j += 1
            i = j + 1
        elif c == "`":
            end = source.find("`", i + 1)
            end = n if end < 0 else end
            yield "IDENT", source[i + 1:end], line
            i = end + 1
        elif c.isalpha() or c == "_":
            j = i
            while j < n and (source[j].isalnum() or source[j] == "_"):
                j += 1
            yield "IDENT", source[i:j], line
            i = j
        elif c.isdigit():
            j = i
            while j < n and (source[j].isalnum() or source[j] in "._"):
                j += 1
            yield "NUM", source[i:j], line
            i = j
        elif c in "()[]{},;":
            yield "PUNCT", c, line
            i += 1
        else:
            j = i
            while j < n and source[j] in "=+-*/<>@$~&%|!?^.:\\":
                j += 1
            if j == i:
                j = i + 1
            yield "OP", source[i:j], line
            i = j


def nim_fragments(source: str, constants: dict[str, str] | None = None,
                  literals: frozenset[str] | set[str] = frozenset(),
                  quoters: frozenset[str] | set[str] = frozenset()
                  ) -> list[Fragment]:
    """Every string expression of a Nim file, joined across `&`.

    An identifier operand that names one of `constants` contributes its
    value. One that names a path in `literals`, or a call of one of
    `quoters` (procs that make a value one literal shell word), contributes
    `NIM_LITERAL`; any other non-literal operand contributes a placeholder.
    """
    constants = constants or {}
    fragments: list[Fragment] = []
    open_: dict[int, Fragment] = {}
    expect: dict[int, bool] = {}
    after: dict[int, bool] = {}
    depth = 0
    history: list[tuple[str, str]] = []
    group_at: dict[int, int] = {}
    groups = 0

    def close(d: int) -> None:
        frag = open_.pop(d, None)
        if frag is not None:
            fragments.append(frag)
        expect[d] = after[d] = False

    tokens = list(_nim_tokens(source))
    for index, (kind, value, line) in enumerate(tokens):
        nxt = tokens[index + 1] if index + 1 < len(tokens) else ("", "", 0)
        if kind == "STR":
            if expect.get(depth) and depth in open_:
                open_[depth].add(value, line)
            else:
                close(depth)
                frag = Fragment(group=group_at.get(depth, 0))
                frag.add(value, line)
                # `Name* = "..."` or `Name = "..."`: remember the name.
                sig = [h for h in history[-3:]]
                if sig and sig[-1] == ("OP", "="):
                    names = [h[1] for h in sig[:-1] if h[0] == "IDENT"]
                    if names:
                        frag.name = names[-1]
                open_[depth] = frag
            expect[depth], after[depth] = False, True
        elif kind == "OP" and value == "&":
            if depth in open_ and after.get(depth):
                expect[depth], after[depth] = True, False
            else:
                close(depth)
                # `Name & "..."`: the concatenation starts with an operand.
                if history and history[-1][0] == "IDENT" and \
                        (len(history) < 2 or history[-2] != ("OP", ".")):
                    frag = Fragment(group=group_at.get(depth, 0))
                    name = history[-1][1]
                    frag.add(constants.get(name, NIM_LITERAL
                                           if name in literals
                                           else PLACEHOLDER), line)
                    open_[depth] = frag
                    expect[depth], after[depth] = True, False
        elif kind == "OP" and value == "$" and expect.get(depth):
            pass  # Nim's `$` on an operand
        elif kind == "IDENT" and expect.get(depth) and depth in open_:
            if nxt[1] not in (".", "(", "[") and value in constants:
                open_[depth].add(constants[value], line)
            elif nxt[1] not in (".", "(", "[") and value in literals or \
                    nxt[1] == "(" and value in quoters:
                open_[depth].add(NIM_LITERAL, line)
            else:
                open_[depth].add(PLACEHOLDER, line)
            expect[depth], after[depth] = False, True
        elif kind == "IDENT" and history and history[-1] == ("OP", "."):
            pass  # part of an operand chain such as `Deps.join`
        elif kind == "PUNCT" and value in "([{":
            depth += 1
            if value == "[":
                groups += 1
                group_at[depth] = groups
            else:
                group_at[depth] = 0
        elif kind == "PUNCT" and value in ")]}":
            close(depth)
            group_at.pop(depth, None)
            depth = max(depth - 1, 0)
            after[depth] = depth in open_
        elif kind == "OP" and value == ".":
            pass
        else:
            close(depth)
        history.append((kind, value))
    for d in sorted(open_, reverse=True):
        close(d)
    return fragments


def nim_constants(source: str) -> dict[str, str]:
    """`Name = "..."` string definitions of a file, resolved in two passes."""
    constants: dict[str, str] = {}
    for _ in range(2):
        for frag in nim_fragments(source, constants):
            if frag.name and PLACEHOLDER not in frag.text:
                constants[frag.name] = frag.text
    return constants


def nim_strings(source: str) -> list[Fragment]:
    return nim_fragments(source, nim_constants(source))


def joined_arrays(fragments: list[Fragment]) -> list[Fragment]:
    """Each `[...]` literal of two or more strings, its elements joined with
    newlines: the script a recipe writes from an array of lines (with
    `.join("\n")`, `mapIt(...).join` or a `printf '%s\n'` of each). A
    script assembled at run time from arrays and procs together, such as
    `@["#!/bin/sh"] & launcherRootLines(...) & @[...]`, is only seen one
    array at a time; launcher_root.nim's lines are checked by its users'
    recipe tests instead."""
    groups: dict[int, list[Fragment]] = {}
    for fragment in fragments:
        if fragment.group:
            groups.setdefault(fragment.group, []).append(fragment)
    joined = []
    for members in groups.values():
        if len(members) < 2:
            continue
        script = Fragment()
        for member in members:
            if script.text:
                script.text += "\n"
            base = len(script.text)
            for start, line in member.pieces:
                script.pieces.append((base + start, line))
            script.text += member.text
        joined.append(script)
    return joined


# --------------------------------------------------------------------------
# Shell: just enough of a reader to follow a printed root to a copy.

@dataclass
class Command:
    words: list[str]
    offset: int
    op: str = ";"          # the operator that ends it
    starts_list: bool = True  # not preceded by `&&` or `||`


def _skip_group(text: str, i: int, opener: str, closer: str) -> int:
    """`text[i]` follows `opener`; returns the index after the matching
    `closer`, honouring quotes and nesting."""
    depth, n = 1, len(text)
    while i < n:
        c = text[i]
        if c == "\\":
            i += 2
            continue
        if c == "'":
            end = text.find("'", i + 1)
            i = n if end < 0 else end + 1
            continue
        if c == '"':
            i = _skip_dquote(text, i + 1)
            continue
        if text.startswith("$(", i) or text.startswith("<(", i):
            i = _skip_group(text, i + 2, "(", ")")
            continue
        if c == "`":
            end = text.find("`", i + 1)
            i = n if end < 0 else end + 1
            continue
        if c == opener:
            depth += 1
        elif c == closer:
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    return n


def _skip_dquote(text: str, i: int) -> int:
    n = len(text)
    while i < n:
        c = text[i]
        if c == "\\":
            i += 2
        elif c == '"':
            return i + 1
        elif text.startswith("$(", i):
            i = _skip_group(text, i + 2, "(", ")")
        elif text.startswith("${", i):
            i = _skip_group(text, i + 2, "{", "}")
        elif c == "`":
            end = text.find("`", i + 1)
            i = n if end < 0 else end + 1
        else:
            i += 1
    return n


def shell_commands(text: str, markers: bool = False) -> list[Command]:
    """Splits shell text into simple commands, keeping each word raw. With
    `markers`, a subshell's `(` and `)` are commands of their own, and a
    function definition `name()` is the one word `name()`."""
    commands: list[Command] = []
    words: list[str] = []
    word, start, i, n = "", 0, 0, len(text)
    starts_list = True

    def end_word():
        nonlocal word
        if word:
            words.append(word)
            word = ""

    def end_command(op: str):
        nonlocal words, starts_list
        end_word()
        if words:
            commands.append(Command(words, start, op, starts_list))
            starts_list = op not in ("&&", "||")
        elif op in ("&&", "||") and commands:
            commands[-1].op = op
            starts_list = False
        words = []

    while i < n:
        c = text[i]
        if not words and not word and c not in " \t\n":
            start = i
        if c == "\\" and i + 1 < n:
            if text[i + 1] == "\n":
                i += 2
                continue
            word += text[i:i + 2]
            i += 2
        elif c == "'":
            end = text.find("'", i + 1)
            end = n - 1 if end < 0 else end
            word += text[i:end + 1]
            i = end + 1
        elif c == '"':
            end = _skip_dquote(text, i + 1)
            word += text[i:end]
            i = end
        elif text.startswith("$(", i) or text.startswith("<(", i) or \
                text.startswith(">(", i):
            end = _skip_group(text, i + 2, "(", ")")
            word += text[i:end]
            i = end
        elif text.startswith("${", i):
            end = _skip_group(text, i + 2, "{", "}")
            word += text[i:end]
            i = end
        elif c == "`":
            end = text.find("`", i + 1)
            end = n - 1 if end < 0 else end
            word += text[i:end + 1]
            i = end + 1
        elif c in " \t":
            end_word()
            i += 1
        elif c == "#" and not word:
            while i < n and text[i] != "\n":
                i += 1
        elif text.startswith("&&", i) or text.startswith("||", i):
            end_command(text[i:i + 2])
            i += 2
        elif text.startswith(";;", i):
            end_command(";")
            i += 2
        elif c in ";\n&":
            end_command(";")
            i += 1
        elif c == "|":
            end_command("|")
            i += 1
        elif markers and c == "(" and text.startswith("()", i) and \
                (word or words):
            if word:
                word += "()"
            else:
                words[-1] += "()"
            end_command(";")
            i += 2
        elif markers and c == "(" and not word:
            end_command(";")
            commands.append(Command(["("], i, ";", starts_list))
            i += 1
        elif markers and c == ")":
            end_command(";")
            commands.append(Command([")"], i, ";", True))
            i += 1
        elif c in "()" and not word or c == ")":
            end_command(";")
            i += 1
        elif c in "<>" and not word:
            # A redirection operator: kept as its own word.
            j = i
            while j < n and text[j] in "<>&0123456789":
                j += 1
            end_word()
            words.append(text[i:j])
            i = j
        else:
            word += c
            i += 1
    end_command(";")
    return commands


def unquote(word: str) -> str:
    out, i, n = [], 0, len(word)
    while i < n:
        c = word[i]
        if c == "'":
            end = word.find("'", i + 1)
            end = n if end < 0 else end
            out.append(word[i + 1:end])
            i = end + 1
        elif c == '"':
            i += 1
        elif c == "\\" and i + 1 < n:
            out.append(word[i + 1])
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def substitutions(word: str) -> list[str]:
    """The command texts of `$(...)`, `<(...)` and backquotes in a word."""
    found, i, n = [], 0, len(word)
    while i < n:
        c = word[i]
        if c == "'" and not _in_dquote(word, i):
            end = word.find("'", i + 1)
            i = n if end < 0 else end + 1
        elif (word.startswith("$(", i) or word.startswith("<(", i)) and \
                not word.startswith("$((", i):
            end = _skip_group(word, i + 2, "(", ")")
            found.append(word[i + 2:end - 1])
            i = end
        elif c == "`":
            end = word.find("`", i + 1)
            end = n if end < 0 else end
            found.append(word[i + 1:end])
            i = end + 1
        else:
            i += 1
    return found


def _in_dquote(word: str, index: int) -> bool:
    return word[:index].count('"') % 2 == 1


def var_refs(word: str) -> set[str]:
    refs, i, n = set(), 0, len(word)
    while i < n:
        c = word[i]
        if c == "'" and not _in_dquote(word, i):
            end = word.find("'", i + 1)
            i = n if end < 0 else end + 1
            continue
        if c == "\\":
            i += 2
            continue
        match = VAR_REF.match(word, i)
        if match:
            refs.add(match[1])
            i = match.end()
        else:
            i += 1
    return refs


def strip_reserved(words: list[str]) -> list[str]:
    i = 0
    while i < len(words) and words[i] in RESERVED:
        i += 1
    return words[i:]


# --------------------------------------------------------------------------
# Copies: what a copy, link or search path may read (SEC-755).
#
# A source is acceptable when everything in it is text the step itself
# wrote: literal text, the engine's `$out`, `$extracted` and `$fetch` (the
# engine replaces them as text before the shell runs), a path the recipe
# computed in Nim (a quoted Nim value, or a same-file name bound to one of
# source_recipe_paths.nim's path procs), and variables the same step
# assigned, unconditionally and outside any subshell, from such text. A
# command's output, a positional parameter, a variable the step did not
# assign that way (one from the environment, another step, `read`, `eval`,
# a loop over anything else, a function), a parameter expansion that can
# change a value (`${root%%/*}`), and a Nim value the lint cannot read are
# not. The one exception is the text `pythonModuleRootCopy` emits, expanded
# from its literal arguments (`module_root_copy` below): it checks a
# printed module root against its command's own prefix before copying.


@dataclass
class Finding:
    offset: int
    form: str


ENGINE_PLACEHOLDERS = (("$extracted", "/EXTRACTED"), ("$fetch", "/FETCH"),
                       ("$out", "/OUT"))
# A quoted Nim value or a Nim-computed path: one literal shell word.
NIM_LITERAL = "\x01"
SPAN_START, SPAN_END = "\x02", "\x03"

# Roots the engine puts in a step's environment: its own install mirror and
# each dependency's (`DEP_<NAME>_ROOT`), like `$out` paths it resolved.
ENGINE_VARIABLE = re.compile(r"OUT_MIRROR|DEP_[A-Z0-9_]+_ROOT")

COPY_HELPER = "pythonModuleRootCopy"
COPY_HELPER_FILE = "python_module_root_guard.nim"   # at the catalog root
HELPER_DEFINITION = re.compile(
    r"\b(?:proc|func|template|macro|method|iterator|converter)\s+"
    r"`?pythonModuleRootCopy\b")
SOURCE_PATH_PROCS = ("sourcePackageInstallPath", "sourcePackageInstallRoot",
                     "sourcePackagePath", "sourcePackageRoot")
SHELL_QUOTERS = ("quoteShell", "quoteShellPosix")

# Copy commands, and the short options of each that take a value.
COPY_VALUE_OPTIONS = {
    "cp": "tS", "gcp": "tS", "mv": "tS", "gmv": "tS", "ln": "tS",
    "gln": "tS", "install": "tmogS", "ginstall": "tmogS",
    "rsync": "efBT", "ditto": "", "scp": "cFiJloPS",
}
LONG_VALUE_OPTIONS = {
    "--target-directory", "--suffix", "--mode", "--owner", "--group",
    "--exclude", "--include", "--filter", "--rsh", "--files-from",
    "--exclude-from", "--include-from", "--chmod", "--temp-dir",
    "--backup-dir", "--compare-dest", "--copy-dest", "--link-dest",
}
COPY_HEADS = frozenset(COPY_VALUE_OPTIONS)
ARCHIVE_HEADS = frozenset("tar bsdtar gtar pax".split())
SHELL_HEADS = frozenset("sh bash dash ash ksh zsh busybox-sh".split())
# Commands that run the rest of their arguments as a command, and the
# options of each that take a value.
WRAPPERS = {
    "command": "", "builtin": "", "exec": "a", "nice": "n", "nohup": "",
    "timeout": "sk", "stdbuf": "ioe", "busybox": "", "toybox": "",
    "sudo": "ugCDhprtTU", "doas": "uC", "setsid": "", "ionice": "cnp",
    "chronic": "", "fakeroot": "isl", "unbuffer": "", "time": "fo",
    "env": "uCS", "xargs": "IdEeLlnPs", "parallel": "jS",
}
DIRTYING = frozenset("eval . source".split())
# A copy command where a command starts: at the start of a line, after an
# operator, a quote or an opening bracket (a script held in a string or a
# here-document), possibly behind a wrapper or a path. `make install` does
# not match.
OPAQUE_COPY = re.compile(
    r"(?:^|[;&|\n'\"({`]|\b(?:then|do|else)\s)\s*"
    r"(?:(?:command|exec|env|nice|nohup|busybox|sudo|\\)\s+)*(?:\S*/)?"
    r"(?:cp|gcp|mv|gmv|ln|gln|install|ginstall|rsync|ditto|scp|"
    r"tar|bsdtar|gtar|pax|cpio)(?![\w.-])", re.MULTILINE)
PATH_PATTERN = re.compile(r"\$(?:[0-9@*#]|\{[0-9@*#])")


def module_root_copy(dep: str, sub: str, dest: str, consumer: str) -> str:
    """The text `pythonModuleRootCopy` (python_module_root_guard.nim)
    emits; a golden test holds the two to the same bytes."""
    return (
        "{ module_cmd=$(command -v " + dep + ") && "
        'module_real=$(readlink -f -- "$module_cmd") && '
        "module_prefix=${module_real%/*/*} && "
        "module_root=$(" + dep + ") && "
        "case $module_root in /*) ;; *) false ;; esac && "
        'module_physical=$(CDPATH= cd -P -- "$module_root" && pwd -P) && '
        '[ "$module_physical" = "$module_prefix/' + MODULE_TREE + '" ] || '
        "{ printf '%s\\n' \"" + consumer + ": " + dep +
        " printed no module root\" >&2; exit 1; }; "
        'mkdir -p "' + dest + '" && '
        'cp -a "$module_physical/' + sub + '" "' + dest + '/" || exit 1; }')


_COMMAND_NAME = re.compile(r"[a-z0-9][a-z0-9._+-]*")
_PLAIN_PART = re.compile(r"[A-Za-z0-9._+-]+")


def _plain_relative(value: str) -> bool:
    if value == ".":
        return True
    parts = value.split("/")
    return bool(value) and all(_PLAIN_PART.fullmatch(p) and p not in (".", "..")
                               for p in parts)


def module_root_copy_arguments_valid(dep: str, sub: str, dest: str,
                                     consumer: str) -> bool:
    """What `pythonModuleRootCopy` asserts of its arguments."""
    match = re.fullmatch(r"\$([A-Za-z_][A-Za-z0-9_]*)(?:/(.*))?", dest)
    if not match:
        return False
    name = match[1]
    if name not in ("out", "extracted") and \
            name.startswith(("out", "extracted", "fetch")):
        return False
    return bool(_COMMAND_NAME.fullmatch(dep)) and _plain_relative(sub) and \
        (match[2] is None or _plain_relative(match[2]) and match[2] != ".") \
        and bool(_COMMAND_NAME.fullmatch(consumer))


def _nim_string_literal(text: str) -> str:
    out = []
    for ch in text:
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ord(ch) < 32:
            out.append(f"\\x{ord(ch):02x}")
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def _call_arguments(source: str, start: int) -> tuple[list[str], int] | None:
    """The top-level arguments of the call whose `(` is at `start`, and the
    index after its `)`."""
    depth, i, n, args, current = 0, start, len(source), [], []
    while i < n:
        c = source[i]
        if c == '"':
            j = i + 1
            while j < n and source[j] != '"':
                j += 2 if source[j] == "\\" else 1
            current.append(source[i:j + 1])
            i = j + 1
            continue
        if c in "([{":
            depth += 1
            if depth == 1:
                i += 1
                continue
        elif c in ")]}":
            depth -= 1
            if depth == 0:
                args.append("".join(current).strip())
                return args, i + 1
        elif c == "," and depth == 1:
            args.append("".join(current).strip())
            current = []
            i += 1
            continue
        current.append(c)
        i += 1
    return None


def _literal_value(expression: str, constants: dict[str, str]) -> str | None:
    """A Nim expression of string literals and same-file constants joined
    with `&`, or None."""
    fragments = nim_fragments("discard " + expression, constants)
    pieces = [f for f in fragments if f.text]
    tokens = [t for t in _nim_tokens(expression)]
    if not tokens:
        return None
    for kind, value, _ in tokens:
        if kind == "IDENT" and value not in constants:
            return None
        if kind not in ("STR", "IDENT") and value != "&":
            return None
    if len(pieces) != 1 or PLACEHOLDER in pieces[0].text:
        if not pieces and all(k == "IDENT" for k, _, _ in tokens) and \
                len(tokens) == 1:
            return constants[tokens[0][1]]
        return None
    return pieces[0].text


def expand_copy_helpers(source: str, constants: dict[str, str]
                        ) -> tuple[str, list[tuple[int, str]]]:
    """`source` with each `pythonModuleRootCopy(...)` call whose arguments
    are literal replaced by a string literal of the text it emits, marked
    as a span; and (line, message) for each call that cannot be expanded."""
    problems = []
    out, last = [], 0
    for match in re.finditer(r"\b" + COPY_HELPER + r"\s*\(", source):
        before = source[max(0, match.start() - 6):match.start()]
        if before.endswith("proc "):
            continue  # a definition: check_module_roots trusts only one
        line = source.count("\n", 0, match.start()) + 1
        if source[:match.start()].rstrip().endswith("."):
            problems.append((line, f"`{COPY_HELPER}` called through a "
                             "module qualifier"))
            continue
        parsed = _call_arguments(source, match.end() - 1)
        if parsed is None:
            problems.append((line, f"`{COPY_HELPER}` call not understood"))
            continue
        args, end = parsed
        values = [_literal_value(arg, constants) for arg in args]
        if len(values) != 4 or any(v is None for v in values):
            problems.append((line, f"`{COPY_HELPER}` with arguments that are "
                             "not string literals or same-file constants"))
            continue
        if not module_root_copy_arguments_valid(*values):
            problems.append((line, f"`{COPY_HELPER}` with arguments it "
                             "refuses"))
            continue
        text = SPAN_START + module_root_copy(*values) + SPAN_END
        out.append(source[last:match.start()])
        out.append(_nim_string_literal(text))
        # Keep the line numbers of what follows.
        out.append("\n" * source.count("\n", match.start(), end))
        last = end
    out.append(source[last:])
    return "".join(out), problems


def literal_path_names(source: str) -> set[str]:
    """Names a file binds to a path computed by source_recipe_paths.nim
    from literal arguments: a literal at run time, not a command's
    output."""
    names = set()
    literal_args = r'"[^"\\\n]*"(?:\s*,\s*"[^"\\\n]*")*'
    for match in re.finditer(
            r"\b(?:let|const|var)?\s*([A-Za-z_]\w*)\*?\s*=\s*(?:" +
            "|".join(SOURCE_PATH_PROCS) + r")\(\s*(?:" + literal_args +
            r")\s*\)", source):
        names.add(match[1])
    return names


def single_quote_procs(source: str) -> set[str]:
    """Same-file procs whose whole body single-quotes their one string
    argument, as `'` & value.replace("'", "'\\''") & `'`."""
    return {match[1] for match in re.finditer(
        r"proc\s+([A-Za-z_]\w*)\*?\s*\(\s*(\w+)\s*:\s*string\s*\)\s*:\s*"
        r"string\s*=\s*\"'\"\s*&\s*\2\.replace\(\s*\"'\"\s*,\s*"
        r"\"'\\\\''\"\s*\)\s*&\s*\"'\"\s*$", source, re.MULTILINE)}


def fragment_spans(fragment: Fragment) -> list[tuple[int, int]]:
    """Replaces the helper-span markers in `fragment` with spaces (keeping
    every offset) and returns the spans they marked."""
    spans, start = [], None
    chars = list(fragment.text)
    for i, ch in enumerate(chars):
        if ch == SPAN_START:
            start = i
            chars[i] = " "
        elif ch == SPAN_END and start is not None:
            spans.append((start, i))
            chars[i] = " "
            start = None
    fragment.text = "".join(chars)
    return spans


@dataclass
class Scope:
    kind: str                 # subshell, group, if, loop, case, function
    conditional: bool
    clean: dict[str, bool]
    values: dict[str, str]
    cwd_clean: bool
    nounset: bool = False


@dataclass
class CopyState:
    clean: dict[str, bool] = field(default_factory=dict)
    values: dict[str, str] = field(default_factory=dict)   # literal values
    why: dict[str, str] = field(default_factory=dict)
    cwd_clean: bool = True
    functions: set[str] = field(default_factory=set)
    # Roots a launcher computes from its own path (`$0`); SEC-763 checks
    # that they stop the script when empty.
    launcher_roots: set[str] = field(default_factory=set)
    nounset: bool = False     # `set -u` is in force

    def copy(self) -> "CopyState":
        return CopyState(dict(self.clean), dict(self.values), dict(self.why),
                         self.cwd_clean, set(self.functions),
                         set(self.launcher_roots), self.nounset)

    def dirty_all(self, why: str) -> None:
        for name in list(self.clean):
            self.clean[name] = False
            self.why[name] = why
        self.values.clear()
        self.cwd_clean = False


def root_like(word: str) -> bool:
    """Whether `word` names `/` itself (`/`, `/.`, `/*`, `//.`), counting a
    Nim value as possibly empty (`quoteShell("") & "/."`)."""
    bare = unquote(word).replace(NIM_LITERAL, "")
    return "/" in bare and bool(re.fullmatch(r"(?:/+(?:\.|\*)?)+/*", bare))


class CopyAnalyzer:
    """Checks every copy, link and search path of one shell text."""

    def __init__(self, spans: list[tuple[int, int]] | None = None):
        self.spans = spans or []

    # ---- what a word may hold

    def unclean(self, word: str, state: CopyState) -> str | None:
        """Why `word` may hold something the step did not write, or None."""
        if substitutions(word):
            return "a command's output"
        if PLACEHOLDER in word:
            return "a Nim value the check cannot read"
        if PATH_PATTERN.search(word):
            return "a positional parameter"
        if unquote(word).startswith("~"):
            return "the home directory"
        for match in re.finditer(r"\$\{([^}]*)\}", word):
            body = match[1]
            if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", body) or \
                    re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*:\?[^$`]*", body):
                continue  # `${NAME:?}` stops the step when NAME is empty
            return f"the parameter expansion ${{{body}}}"
        for name in sorted(var_refs(word)):
            if ENGINE_VARIABLE.fullmatch(name):
                # Left unset when the dependency's tree is missing: trusted
                # only where an empty value stops the step.
                unguarded = re.search(
                    r"\$(?:" + name + r"(?![A-Za-z0-9_])|\{" + name +
                    r"(?![A-Za-z0-9_:])|\{" + name + r":(?!\?))", word)
                if state.nounset or not unguarded:
                    continue
                return (f"${name}, which is unset when that tree is missing "
                        f"(write ${{{name}:?}} or run under set -u)")
            if not state.clean.get(name, False):
                return state.why.get(
                    name, f"${name}, which this step does not assign")
        return None

    def empty(self, value: str) -> bool:
        return unquote(value).replace(NIM_LITERAL, "x") == ""

    # ---- the walk

    def run(self, text: str, state: CopyState | None = None, base: int = 0,
            in_span=None) -> list[Finding]:
        self.depth = getattr(self, "depth", 0) + 1
        if self.depth == 1:
            self.text = text   # the whole step, for scripts it cannot read
        try:
            return self._run(text, state, base)
        finally:
            self.depth -= 1

    def _run(self, text: str, state: CopyState | None,
             base: int) -> list[Finding]:
        state = state or CopyState()
        findings: list[Finding] = []
        commands = shell_commands(text, markers=True)
        scopes: list[Scope] = []
        pipeline: list[Command] = []
        has_span = bool(self.spans) and base == 0
        pending_function = False
        for index, command in enumerate(commands):
            offset = base + command.offset
            if base == 0 and any(s <= command.offset < e
                                 for s, e in self.spans):
                continue
            words = command.words
            conditional = not command.starts_list or any(
                s.conditional for s in scopes)
            # Scopes.
            if words == ["("]:
                scopes.append(Scope("subshell", conditional,
                                    dict(state.clean), dict(state.values),
                                    state.cwd_clean, state.nounset))
                continue
            if words == [")"]:
                if scopes and scopes[-1].kind == "subshell":
                    scope = scopes.pop()
                    state.clean, state.values = scope.clean, scope.values
                    state.cwd_clean = scope.cwd_clean
                    state.nounset = scope.nounset
                continue
            head_word = words[0]
            if head_word.endswith("()") and len(words) == 1:
                state.functions.add(head_word[:-2])
                pending_function = True
                if has_span:
                    findings.append(Finding(offset, "a function defined "
                                            f"beside {COPY_HELPER}"))
                continue
            if head_word == "{":
                kind = "function" if pending_function else "group"
                pending_function = False
                scopes.append(Scope(kind, conditional or kind == "function",
                                    dict(state.clean), dict(state.values),
                                    state.cwd_clean, state.nounset))
                words = words[1:]
                if not words:
                    continue
                conditional = True if kind == "function" else conditional
            if head_word in ("if", "while", "until", "case", "for"):
                scopes.append(Scope(head_word, True, dict(state.clean),
                                    dict(state.values), state.cwd_clean,
                                    state.nounset))
                conditional = True
            closing = None
            if words and words[0] in ("}", "fi", "done", "esac"):
                closing = words[0]
            words = strip_reserved(words)
            for word in command.words:
                for inner in substitutions(word):
                    # A substitution runs in a subshell.
                    findings += self.run(inner, state.copy(), offset)
            in_pipe = command.op == "|" or (
                pipeline and pipeline[-1].op == "|")
            pipeline = pipeline + [command] if in_pipe else [command]
            if words:
                target = state.copy() if in_pipe else state
                self.step(words, command, pipeline, target, conditional,
                          findings, offset, has_span)
            if closing:
                self.close(scopes, state, closing)
            if command.op != "|":
                pipeline = []
        return findings

    @staticmethod
    def close(scopes: list[Scope], state: CopyState, closing: str) -> None:
        kinds = {"}": ("group", "function"), "fi": ("if",),
                 "done": ("while", "until", "for"), "esac": ("case",)}
        while scopes and scopes[-1].kind == "subshell":
            break
        if not scopes or scopes[-1].kind not in kinds[closing]:
            return
        scope = scopes.pop()
        if scope.kind == "function":
            # The body runs when the function is called, not here.
            state.clean, state.values = scope.clean, scope.values
            state.cwd_clean = scope.cwd_clean
            state.nounset = scope.nounset
            return
        if scope.conditional:
            for name in set(state.clean) | set(scope.clean):
                state.clean[name] = scope.clean.get(name, False) and \
                    state.clean.get(name, False)
                if state.values.get(name) != scope.values.get(name):
                    state.values.pop(name, None)
            state.cwd_clean = state.cwd_clean and scope.cwd_clean

    def assign(self, name: str, value: str, state: CopyState,
               conditional: bool) -> None:
        if FROM_ZERO.search(value) or (var_refs(value) and all(
                ref in state.launcher_roots for ref in var_refs(value))):
            state.launcher_roots.add(name)
        else:
            state.launcher_roots.discard(name)
        why = self.unclean(value, state)
        if why is None and self.empty(value):
            why = f"${name}, which this step sets empty"
        clean = why is None and (not conditional or
                                 state.clean.get(name, False))
        if why is None and conditional and not clean:
            why = f"${name}, which this step assigns only conditionally"
        state.clean[name] = clean
        if clean:
            state.why.pop(name, None)
            bare = unquote(value)
            if "$" not in bare and NIM_LITERAL not in bare:
                state.values[name] = bare
            else:
                state.values.pop(name, None)
        else:
            state.why[name] = why or f"${name}"
            state.values.pop(name, None)

    def dirty(self, name: str, state: CopyState, why: str) -> None:
        state.clean[name] = False
        state.why[name] = why
        state.values.pop(name, None)

    def step(self, words: list[str], command: Command,
             pipeline: list[Command], state: CopyState, conditional: bool,
             findings: list[Finding], offset: int, has_span: bool) -> None:
        # Assignments: alone they set the variable; before a command, they
        # are that command's environment and its words still see the old
        # values.
        prefix = []
        while words and ASSIGNMENT.match(words[0]):
            prefix.append(ASSIGNMENT.match(words[0]))
            words = words[1:]
        for match in prefix:
            self.search_path(match[1], match[2], state, findings, offset)
            if match[1] == "PATH" and has_span:
                findings.append(Finding(offset, f"PATH set beside "
                                        f"{COPY_HELPER}"))
        if not words:
            for match in prefix:
                self.assign(match[1], match[2], state, conditional)
                if match[1] == "IFS":
                    state.dirty_all("a variable split by a changed IFS")
            return
        head = unquote(words[0])
        if head in ("local", "declare", "typeset") and any(
                unquote(w).startswith("-") and "n" in unquote(w)[1:]
                for w in words[1:]):
            findings.append(Finding(offset, f"a name reference (`{head} -n`)"))
            state.dirty_all(f"a variable after `{head} -n`")
            return
        if head == "set":
            flags = [unquote(w) for w in words[1:]]
            for i, flag in enumerate(flags):
                on = flag.startswith("-") and not flag.startswith("--") and (
                    "u" in flag[1:] or flag == "-o" and
                    flags[i + 1:i + 2] == ["nounset"])
                off = flag.startswith("+") and (
                    "u" in flag[1:] or flag == "+o" and
                    flags[i + 1:i + 2] == ["nounset"])
                if off:
                    state.nounset = False
                elif on and not conditional:
                    state.nounset = True
            return
        if head == "trap":
            if len(words) > 2:
                # The body runs later, with whatever the step holds then.
                for finding in self.run(unquote(words[1]), CopyState(), 0):
                    findings.append(Finding(offset, "a `trap` body with "
                                            + finding.form))
            return
        if head in ("export", "local", "readonly", "declare", "typeset"):
            for word in words[1:]:
                match = ASSIGNMENT.match(word)
                if match:
                    self.search_path(match[1], match[2], state, findings,
                                     offset)
                    if match[1] == "PATH" and has_span:
                        findings.append(Finding(
                            offset, f"PATH set beside {COPY_HELPER}"))
                    self.assign(match[1], match[2], state, conditional)
                    if match[1] == "IFS":
                        state.dirty_all("a variable split by a changed IFS")
            return
        if head == "for" and len(words) >= 2:
            name = words[1]
            items = words[3:] if len(words) > 2 and words[2] == "in" else []
            whys = [self.unclean(item, state) for item in items]
            why = next((w for w in whys if w), None)
            if not items:
                why = "the positional parameters"
            if why:
                self.dirty(name, state, f"${name}, a loop over {why}")
            else:
                state.clean[name] = True
                state.values.pop(name, None)
                state.why.pop(name, None)
            return
        if head in ("read", "getopts", "mapfile", "readarray", "unset"):
            for word in words[1:]:
                if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", word):
                    self.dirty(word, state, f"${word}, set by `{head}`")
            return
        if head == "printf" and len(words) > 2 and words[1] == "-v":
            self.dirty(words[2], state, f"${words[2]}, set by `printf -v`")
            return
        if head == "alias":
            findings.append(Finding(offset, "`alias` in a step"))
            return
        if head == "hash" and has_span:
            findings.append(Finding(offset, f"`{head}` beside {COPY_HELPER}"))
        if head in ("cd", "pushd", "popd"):
            args = [w for w in words[1:] if not unquote(w).startswith("-")]
            if head != "cd" or not args or unquote(args[0]) == "-" or \
                    self.unclean(args[0], state) or root_like(args[0]):
                state.cwd_clean = False
            elif conditional:
                state.cwd_clean = state.cwd_clean and \
                    unquote(args[0]).startswith("/")
            elif unquote(args[0]).startswith("/"):
                state.cwd_clean = True
            return
        if head in DIRTYING or head in state.functions:
            if head in (".", "source"):
                self.opaque(head, findings, offset)
            if head == "eval":
                script = " ".join(unquote(w) for w in words[1:])
                findings.extend(Finding(offset, f.form)
                                for f in self.run(script, state.copy(), 0))
            state.dirty_all(f"a variable after `{head}`")
            return
        self.command(words, pipeline, state, findings, offset)

    # ---- search paths

    def search_path(self, name: str, value: str, state: CopyState,
                    findings: list[Finding], offset: int) -> None:
        if name not in SEARCH_PATHS:
            return
        for element in _split_top(value, ":"):
            bare = element.replace('"', "")
            # The caller's own entries, as `${NAME:+:$NAME}` appends them.
            bare = re.sub(r"\$\{" + name + r":\+:?\$\{?" + name + r"\}?\}",
                          "", bare)
            if not bare:
                continue
            why = self.unclean('"' + bare + '"', state)
            if why and not self.launcher_root(bare, state):
                findings.append(Finding(
                    offset, f"{name} from {why}"))
                return

    @staticmethod
    def launcher_root(element: str, state: CopyState) -> bool:
        """A launcher's own root (SEC-763 checks how it is computed)."""
        names = var_refs(element)
        return bool(names) and not substitutions(element) and all(
            name in state.launcher_roots for name in names)

    # ---- one command

    def resolve_head(self, words: list[str], state: CopyState
                     ) -> tuple[str, list[str]] | None:
        """The command `words` runs once wrappers are set aside, and its
        arguments; None when its name is not known text."""
        while words:
            head = unquote(words[0])
            if re.fullmatch(r"\$\{?([A-Za-z_][A-Za-z0-9_]*)\}?", head) or \
                    re.fullmatch(r'"\$\{?([A-Za-z_][A-Za-z0-9_]*)\}?"',
                                 words[0]):
                name = var_refs(words[0]).pop()
                if name in state.values:
                    head = state.values[name]
                else:
                    return None
            elif PLACEHOLDER in head or NIM_LITERAL in head:
                # Named by a Nim value: left to that value (same-file
                # constants are read; no copy command is spelled in
                # another file of the catalog).
                return NIM_LITERAL, words
            elif "$" in head or "`" in head:
                return None
            base = head.rsplit("/", 1)[-1]
            if base in WRAPPERS and base not in ("xargs", "parallel"):
                rest = words[1:]
                value_options = WRAPPERS[base]
                while rest:
                    bare = unquote(rest[0])
                    if base == "env" and ASSIGNMENT.match(rest[0]):
                        rest = rest[1:]
                        continue
                    if bare == "--":
                        rest = rest[1:]
                        break
                    if not bare.startswith("-") or bare == "-":
                        break
                    if base == "env" and bare in ("-S", "--split-string") \
                            and len(rest) > 1:
                        return ("sh", ["sh", "-c", rest[1]] + rest[2:])
                    takes = len(bare) == 2 and bare[1] in value_options
                    rest = rest[2:] if takes else rest[1:]
                if base == "timeout" and rest:
                    rest = rest[1:]  # the duration
                if base in ("busybox", "toybox") and rest and \
                        unquote(rest[0]) in SHELL_HEADS | {"sh"}:
                    pass
                words = rest
                continue
            return base, words
        return None

    def command(self, words: list[str], pipeline: list[Command],
                state: CopyState, findings: list[Finding],
                offset: int) -> None:
        resolved = self.resolve_head(words, state)
        if resolved is None:
            # A command named by a shell variable or a command's output
            # might be any copy.
            for word in words[1:]:
                why = self.unclean(word, state)
                if why:
                    findings.append(Finding(
                        offset, f"a command whose name the check cannot "
                        f"read, given {why}"))
                    return
            return
        base, words = resolved
        args = words[1:]
        if base in COPY_HEADS:
            for word in self.copy_sources(base, args):
                self.source(base, word, state, findings, offset)
        elif base in ARCHIVE_HEADS:
            self.archive(base, args, state, findings, offset)
        elif base == "cpio":
            if args and not self.fed_by_clean_find(pipeline, state):
                findings.append(Finding(offset, "`cpio` reading a file list "
                                        "the step did not write"))
        elif base in ("xargs", "parallel"):
            rest = args
            options = WRAPPERS[base]
            while rest and unquote(rest[0]).startswith("-"):
                bare = unquote(rest[0])
                takes = len(bare) == 2 and bare[1] in options
                rest = rest[2:] if takes else rest[1:]
            inner = self.resolve_head(rest, state) if rest else None
            runs = inner is None or inner[0] in COPY_HEADS | ARCHIVE_HEADS | \
                SHELL_HEADS | {"cpio", "eval"}
            if rest and runs and not self.fed_by_clean_find(pipeline, state):
                findings.append(Finding(offset, f"`{base}` feeding a copy "
                                        "names the step did not write"))
            if rest:
                self.command(rest, [], state, findings, offset)
        elif base == "find":
            actions = [i for i, w in enumerate(args)
                       if unquote(w) in ("-exec", "-execdir", "-ok",
                                         "-okdir")]
            for i in actions:
                inner = args[i + 1:]
                end = next((j for j, w in enumerate(inner)
                            if unquote(w) in (";", "+")), len(inner))
                inner = inner[:end]
                resolved_inner = self.resolve_head(inner, state) \
                    if inner else None
                runs = resolved_inner is None or resolved_inner[0] in \
                    COPY_HEADS | ARCHIVE_HEADS | SHELL_HEADS | {"cpio"}
                if runs and not self.clean_find_paths(args, state):
                    findings.append(Finding(offset, "`find -exec` copying "
                                            "paths the step did not write"))
                if inner:
                    self.command([w for w in inner if unquote(w) != "{}"],
                                 [], state, findings, offset)
        elif base in SHELL_HEADS:
            bare = [unquote(w) for w in args]
            position = next((i for i, w in enumerate(bare)
                             if w.startswith("-") and not w.startswith("--")
                             and "c" in w[1:]), None)
            if position is not None and position + 1 < len(args):
                script = unquote(args[position + 1])
                findings.extend(Finding(offset, f.form) for f in
                                self.run(script, CopyState(), 0))
            elif args or len(pipeline) > 1:
                # Its script comes from a file, stdin or a here-document.
                # (A bare `sh` line, as in a list of tool names, reads
                # nothing the step gave it.)
                self.opaque(base, findings, offset)
        elif PYTHON.fullmatch(base):
            text = " ".join(unquote(w) for w in args)
            if re.search(r"\bshutil\b|copytree|copy2|copyfile", text):
                for word in args:
                    if unquote(word).startswith("-"):
                        continue
                    why = self.unclean(word, state)
                    if why:
                        findings.append(Finding(
                            offset, f"`{base}` copying from {why}"))
                        return

    def opaque(self, cmd: str, findings: list[Finding],
               offset: int) -> None:
        """A shell reading its script from stdin or a file, or a sourced
        file: the check cannot read that script, so the step may hold no
        copy command and no command substitution anywhere."""
        text = getattr(self, "text", "")
        if "$(" in text or "`" in text or OPAQUE_COPY.search(text):
            findings.append(Finding(
                offset, f"`{cmd}` running a script the check cannot read, "
                "in a step that copies or runs commands"))

    def source(self, cmd: str, word: str, state: CopyState,
               findings: list[Finding], offset: int) -> None:
        why = self.unclean(word, state)
        if why:
            findings.append(Finding(offset, f"`{cmd}` from {why}"))
        elif root_like(word):
            findings.append(Finding(offset, f"`{cmd}` from the root "
                                    "directory"))
        elif not state.cwd_clean and not unquote(word).startswith("/"):
            findings.append(Finding(
                offset, f"`{cmd}` of a relative path after `cd` into a "
                "directory the step did not write"))

    def clean_find_paths(self, args: list[str], state: CopyState) -> bool:
        paths = []
        for word in args:
            bare = unquote(word)
            if bare.startswith("-") or bare in ("(", "!"):
                break
            paths.append(word)
        if not paths:
            return state.cwd_clean
        for word in paths:
            if self.unclean(word, state):
                return False
            if not state.cwd_clean and not unquote(word).startswith("/"):
                return False
        return True

    def fed_by_clean_find(self, pipeline: list[Command],
                          state: CopyState) -> bool:
        if len(pipeline) < 2:
            return False
        upstream = strip_reserved(pipeline[-2].words)
        resolved = self.resolve_head(upstream, state) if upstream else None
        return resolved is not None and resolved[0] == "find" and \
            self.clean_find_paths(resolved[1][1:], state)

    @staticmethod
    def copy_sources(cmd: str, args: list[str]) -> list[str]:
        """The operands of a copy command that it reads from."""
        value_options = COPY_VALUE_OPTIONS.get(cmd, "")
        operands, target_given, i = [], False, 0
        no_sources = False
        while i < len(args):
            arg = args[i]
            bare = unquote(arg)
            if bare == "--":
                operands += args[i + 1:]
                break
            if bare in ("<", ">", ">>", "2>", "2>>", "&>", "<<<") or \
                    re.fullmatch(r"\d*[<>]+&?\d*-?", bare):
                i += 2 if not re.search(r"&\d", bare) else 1
                continue
            if bare.startswith("--") and len(bare) > 2:
                name = bare.split("=", 1)[0]
                if name == "--target-directory":
                    target_given = True
                if name == "--directory" and cmd in ("install",
                                                     "ginstall"):
                    no_sources = True
                if name in LONG_VALUE_OPTIONS and "=" not in bare:
                    i += 2
                    continue
                i += 1
                continue
            if bare.startswith("-") and len(bare) > 1:
                cluster = bare[1:]
                for j, letter in enumerate(cluster):
                    if letter == "d" and cmd in ("install", "ginstall"):
                        no_sources = True
                    if letter in value_options:
                        if letter == "t":
                            target_given = True
                        if j == len(cluster) - 1:
                            i += 1  # the value is the next word
                        break
                i += 1
                continue
            operands.append(arg)
            i += 1
        if no_sources:
            return []
        if target_given or cmd == "ln" and len(operands) == 1:
            return operands
        return operands[:-1] if len(operands) > 1 else operands

    def archive(self, cmd: str, args: list[str], state: CopyState,
                findings: list[Finding], offset: int) -> None:
        create, directories, operands, i = cmd == "pax", [], [], 0
        while i < len(args):
            arg = args[i]
            bare = unquote(arg)
            if bare in ("-C", "--directory") and i + 1 < len(args):
                directories.append(args[i + 1])
                i += 2
                continue
            if bare.startswith("--directory="):
                directories.append(arg.split("=", 1)[1])
            elif bare.startswith("-C") and len(bare) > 2:
                directories.append(bare[2:])
            elif bare in ("--create", "--append", "--update") or (
                    i == 0 and not bare.startswith("-") and
                    any(c in bare for c in "cru")) or (
                    bare.startswith("-") and not bare.startswith("--") and
                    any(c in bare[1:] for c in "cru")):
                create = True
                if "f" in bare and i + 1 < len(args):
                    i += 2
                    continue
            elif bare in ("-f", "--file") or (
                    bare.startswith("-") and not bare.startswith("--") and
                    bare.endswith("f")) or (
                    i == 0 and not bare.startswith("-") and "f" in bare):
                i += 2
                continue
            elif cmd == "pax" and bare == "-r":
                create = False
            elif not bare.startswith("-"):
                operands.append(arg)
            i += 1
        for directory in directories:
            why = self.unclean(directory, state)
            if why:
                findings.append(Finding(offset, f"`{cmd} -C` into {why}"))
            elif create and root_like(directory):
                findings.append(Finding(offset, f"`{cmd} -C` into the root "
                                        "directory"))
        if create:
            for word in operands:
                self.source(cmd, word, state, findings, offset)


def exits(commands: list[Command], index: int) -> bool:
    """Whether the commands from `index` print at most a diagnostic and
    then leave the step."""
    while index < len(commands):
        words = commands[index].words
        if words and words[0] == "{":
            words = words[1:]
        if words and words[0] in ("exit", "return"):
            return True
        if not words or words[0] not in ("printf", "echo"):
            return False
        index += 1
    return False


# --------------------------------------------------------------------------
# Roots computed at run time (SEC-763): a launcher or step that derives a
# directory from its own path (`$0`) must stop when that comes back empty
# instead of using it, and a search path must never get an empty element,
# which Python, Perl and the dynamic loader read as the working directory.

SEARCH_PATHS = frozenset(
    "PYTHONPATH PERL5LIB PERLLIB RUBYLIB NODE_PATH LD_LIBRARY_PATH "
    "GEM_PATH".split())
FROM_ZERO = re.compile(r"\$(?:0(?![0-9])|\{0[}%#:])")
ROOT_COMPUTATION = re.compile(r"\bcd\b|readlink|realpath")
# (`dirname` and `${0%/*}` always produce something; `cd` and link
# resolution can fail and leave the root empty.)


@dataclass
class RootState:
    computed: dict[str, bool] = field(default_factory=dict)  # var: checked
    errexit: bool = False


class RootUseAnalyzer:
    """Follows roots computed from `$0` to their uses."""

    def from_zero(self, word: str, state: RootState) -> bool:
        return bool(FROM_ZERO.search(word)) or any(
            name in state.computed for name in var_refs(word))

    def unchecked(self, word: str, state: RootState) -> bool:
        """Whether `word` uses a root computed from `$0` that may be empty."""
        if any(FROM_ZERO.search(inner) and ROOT_COMPUTATION.search(inner)
               for inner in substitutions(word)):
            return True
        return any(not state.computed.get(name, True)
                   for name in var_refs(word))

    @staticmethod
    def chain_exits(commands: list[Command], index: int) -> bool:
        """Whether a failure of command `index` reaches an `exit`."""
        while index < len(commands):
            op = commands[index].op
            if op == "||":
                return exits(commands, index + 1)
            if op != "&&":
                return False
            index += 1
        return False

    def run(self, text: str) -> list[Finding]:
        state = RootState()
        findings: list[Finding] = []
        commands = shell_commands(text)
        for index, command in enumerate(commands):
            offset = command.offset
            words = strip_reserved(command.words)
            if not words:
                continue
            if words[0] == "set" and any(
                    w.startswith("-") and "e" in w for w in words[1:]):
                state.errexit = True
                continue
            fails_closed = self.chain_exits(commands, index) or (
                state.errexit and command.starts_list and
                command.op not in ("&&", "||"))
            if words[0] in ("export", "local", "readonly"):
                words = words[1:]
            while words and ASSIGNMENT.match(words[0]):
                match = ASSIGNMENT.match(words[0])
                self.assign(match[1], match[2], command, fails_closed, state,
                            findings, offset)
                words = words[1:]
            if not words:
                continue
            head = unquote(words[0])
            if head in ("[", "test"):
                body = words[1:-1] if head == "[" else words[1:]
                if len(body) == 2 and body[0] in ("-n", "-d", "-e") and \
                        self.chain_exits(commands, index):
                    for name in var_refs(body[1]):
                        if name in state.computed:
                            state.computed[name] = True
                continue
            if head == "case":
                continue
            for word in words:
                if self.unchecked(word, state):
                    findings.append(Finding(
                        offset, "uses a root computed from $0 without "
                        "stopping when it is empty"))
                    break
        return findings

    def assign(self, name: str, value: str, command: Command,
               fails_closed: bool, state: RootState,
               findings: list[Finding], offset: int) -> None:
        if name in SEARCH_PATHS and value.replace('"', "") != "":
            # (An empty value is no search path at all.)
            form = self.empty_element(name, value, state)
            if form is None and self.unchecked(value, state):
                form = (f"{name} from a root computed from $0 without "
                        "stopping when it is empty")
            if form:
                findings.append(Finding(offset, form))
        if self.from_zero(value, state):
            if substitutions(value) or FROM_ZERO.search(value):
                # A fresh computation: checked only when its failure stops
                # the script.
                checked = fails_closed or not any(
                    ROOT_COMPUTATION.search(inner)
                    for inner in substitutions(value))
            else:
                checked = all(state.computed.get(ref, True)
                              for ref in var_refs(value))
            if command.starts_list or name not in state.computed:
                state.computed[name] = checked
            else:
                # A conditional assignment leaves the other branch's value.
                state.computed[name] = state.computed[name] and checked
        elif command.starts_list:
            state.computed.pop(name, None)

    def empty_element(self, name: str, value: str, state: RootState
                      ) -> str | None:
        """How a search-path value can get an empty element, if it can."""
        for element in _split_top(value, ":"):
            bare = element.replace('"', "")
            # Set `${X:+...}` alternatives aside: they add nothing when X is
            # empty.
            core = re.sub(r"\$\{\w+:\+[^}]*\}", "", bare)
            if bare == "" or (core == "" and bare == element.replace('"', "")
                              and not re.search(r"\$\{\w+:\+", bare)):
                return f"{name} with an empty element"
            if core == "":
                continue
            if re.fullmatch(r"\$\{?" + name + r"\}?", core):
                return (f"{name} with a bare ${name}, empty when it is "
                        f"unset (append it as ${{{name}:+:${name}}})")
            literal = re.sub(r"\$\([^)]*\)|\$\{[^}]*\}|\$\w+|`[^`]*`", "",
                             core)
            if literal:
                continue
            if substitutions(core):
                return (f"{name} element from a command's output, empty "
                        "when it prints nothing")
            if any(not state.computed.get(ref, True)
                   for ref in var_refs(core)):
                return (f"{name} element from a root computed from $0 "
                        "that may be empty")
        return None


def _split_top(value: str, separator: str) -> list[str]:
    """`value` split at `separator` outside `$(...)`, `${...}` and single
    quotes."""
    parts, current, depth, i, single = [], [], 0, 0, False
    while i < len(value):
        c = value[i]
        if c == "'" and not depth:
            single = not single
        elif value.startswith("$(", i) or value.startswith("${", i):
            depth += 1
            current.append(value[i:i + 2])
            i += 2
            continue
        elif c in ")}" and depth:
            depth -= 1
        elif c == separator and not depth and not single:
            parts.append("".join(current))
            current = []
            i += 1
            continue
        current.append(c)
        i += 1
    parts.append("".join(current))
    return parts


def _echo_body(args: list[str]) -> str:
    while args and unquote(args[0]) in ("-n", "-e", "-E"):
        args = args[1:]
    return " ".join(unquote(arg) for arg in args) + "\n"


def _printf_body(args: list[str]) -> str:
    form = unquote(args[0])
    values = [unquote(arg) for arg in args[1:]]
    if form == "%s\\n":
        return "".join(value + "\n" for value in values)
    return form.replace("\\n", "\n").replace("\\t", "\t") \
        .replace("%%", "%").replace("\\\\", "\\")


HEREDOC = re.compile(
    r"<<-?\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1[^\n]*\n(.*?)\n\t*\2(?:\n|$)",
    re.DOTALL)


def written_scripts(text: str) -> list[tuple[int, str]]:
    """Scripts a step writes to a file: with `printf` or `echo` redirected
    with `>` and appended to with `>>` (each file's lines joined), and with
    `cat <<EOF` here-documents. (offset of the first write, text)."""
    files: dict[str, list] = {}
    order: list[str] = []
    for command in shell_commands(text):
        words = strip_reserved(command.words)
        if not words or unquote(words[0]) not in ("printf", "echo"):
            continue
        redirect = next((i for i, w in enumerate(words)
                         if w in (">", ">>")), None)
        if redirect is None or redirect + 1 >= len(words):
            continue
        args = words[1:redirect]
        if not args:
            continue
        body = _printf_body(args) if unquote(words[0]) == "printf" \
            else _echo_body(args)
        target = unquote(words[redirect + 1])
        if words[redirect] == ">" or target not in files:
            files[target] = [command.offset, ""]
            order.append(target)
        files[target][1] += body
    scripts = []
    for target in dict.fromkeys(order):
        offset, body = files[target]
        if body.startswith("#!") or FROM_ZERO.search(body):
            scripts.append((offset, body))
    for match in HEREDOC.finditer(text):
        body = match[3]
        if body.startswith("#!") or FROM_ZERO.search(body):
            scripts.append((match.start(), body))
    return scripts


# --------------------------------------------------------------------------
# Launchers that run Python (SEC-755, SEC-763): a script the catalog installs
# must not let the working directory onto the module path. `python3 -c` and
# `-m` put it first, and `python3 script.py` the script's directory, unless
# the interpreter runs with `-P` (Python 3.11+) or `-I` (which implies `-P`
# from 3.11 on). Any short-option cluster before the first `-c`, `-m` or
# script operand counts, so `-IP`, `-I -S` and `-BP` pass. Build steps are
# not launchers and are not held to this, except where one `exec`s Python,
# which is how a launcher line reads when it is seen outside its script.

PYTHON = re.compile(r"(?:.*/)?(?:python(?:3(?:\.\d+)?(?:-[a-z0-9-]+)?)?|"
                    r"pypy3?(?:\.\d+)?)")
# (`python3-with-modules` is an interpreter; `python-<name>` commands are
# module-root printers, not Python.)
PYTHON_VARIABLE = re.compile(r"[A-Za-z0-9_]*PY[A-Za-z0-9_]*", re.IGNORECASE)


def python_without_p(script: str, exec_only: bool = False
                     ) -> list[Finding]:
    """Python runs in `script` without -P or -I. With `exec_only`, only
    those a script hands itself over to with `exec`: a launcher line seen
    on its own, outside its script."""
    findings = []
    interpreters: dict[str, bool] = {}   # variable: names Python
    for command in shell_commands(script):
        words = strip_reserved(command.words)
        if words and words[0] in ("export", "readonly", "local"):
            words = words[1:]
        assignments = []
        while words and ASSIGNMENT.match(words[0]):
            assignments.append(ASSIGNMENT.match(words[0]))
            words = words[1:]
        if not words:
            for match in assignments:
                value = unquote(match[2])
                inner = " ".join(substitutions(match[2]))
                interpreters[match[1]] = bool(
                    PYTHON.fullmatch(value) or re.search(
                        r"\bpython(?:3(?:\.\d+)?(?:-[a-z0-9-]+)?)?\b",
                        inner))
            continue
        if exec_only and (not words or unquote(words[0]) != "exec"):
            continue
        while words and unquote(words[0]) in ("exec", "command", "env",
                                              "nice"):
            words = words[1:]
            while words and (ASSIGNMENT.match(words[0]) or
                             unquote(words[0]).startswith("-")):
                words = words[1:]
        if not words:
            continue
        head = unquote(words[0])
        if head.rsplit("/", 1)[-1] in SHELL_HEADS:
            # `sh -c '...'`: its script's lines are launcher lines too.
            bare = [unquote(w) for w in words[1:]]
            position = next((i for i, w in enumerate(bare)
                             if w.startswith("-") and not w.startswith("--")
                             and "c" in w[1:]), None)
            if position is not None and position + 1 < len(bare):
                findings += [Finding(command.offset, f.form) for f in
                             python_without_p(bare[position + 1])]
            continue
        variable = re.fullmatch(r"\$\{?([A-Za-z_][A-Za-z0-9_]*)\}?", head)
        if variable:
            name = variable[1]
            named = interpreters.get(name)
            if named is None:
                named = bool(PYTHON_VARIABLE.fullmatch(name))
            if not named:
                continue
        elif not PYTHON.fullmatch(head):
            continue
        flags = ""
        for word in words[1:]:
            bare = unquote(word)
            if bare in ("-c", "-m") or not bare.startswith("-") or \
                    bare.startswith("--"):
                break
            flags += bare[1:]
            if "c" in bare[1:] or "m" in bare[1:]:
                break
        if "P" not in flags and "I" not in flags:
            findings.append(Finding(
                command.offset, f"`{head}` run without -P or -I"))
    return findings


PYTHON_SHEBANG = re.compile(
    r"#!\s*(?:\S*/)?(?:env\s+(?:-S\s+)?)?(?:python|pypy)[A-Za-z0-9._-]*"
    r"(?P<rest>(?:\s.*)?)$")
EXEC_DIRS = re.compile(r"/(?:s?bin|libexec)(?:/|\"?$)")


def entry_script_findings(script: str) -> list[Finding]:
    """A script that starts Python through its own `#!` line runs with its
    directory first on the module path unless the line passes -P or -I."""
    first = script.split("\n", 1)[0].strip()
    match = PYTHON_SHEBANG.match(first)
    if not match:
        return []
    flags = "".join(word[1:] for word in match["rest"].split()
                    if word.startswith("-") and not word.startswith("--"))
    if "P" in flags or "I" in flags:
        return []
    return [Finding(0, "Python entry script without -P or -I in its #! line")]


def caller_path_findings(script: str, exports_only: bool = False
                         ) -> list[Finding]:
    """A launcher that passes the caller's search path on as it is keeps
    the caller's empty entries, which stand for the working directory."""
    findings = []
    for command in shell_commands(script):
        words = strip_reserved(command.words)
        exported = bool(words) and words[0] == "export"
        if exported:
            words = words[1:]
        if exports_only and not exported:
            continue
        for word in words:
            match = ASSIGNMENT.match(word)
            if not match:
                break
            name, value = match[1], match[2]
            if name in SEARCH_PATHS and name in var_refs(value):
                findings.append(Finding(
                    command.offset,
                    f"passes the caller's {name} on with its empty entries"))
    return findings


def shipped_python_installs(text: str) -> list[Finding]:
    """A step that installs a `.py` file of the package as an executable in
    bin, sbin or libexec."""
    findings = []
    for command in shell_commands(text):
        words = strip_reserved(command.words)
        if not words or unquote(words[0]) not in ("cp", "install", "ln",
                                                  "mv"):
            continue
        operands = [w for w in words[1:] if not unquote(w).startswith("-")]
        if len(operands) < 2:
            continue
        sources, target = operands[:-1], unquote(operands[-1])
        if EXEC_DIRS.search(target) and any(
                unquote(w).endswith(".py") for w in sources):
            findings.append(Finding(
                command.offset, "installs a Python script as an executable"))
    return findings


def launcher_scripts(fragments: list[Fragment]) -> list[tuple[Fragment, int,
                                                              str]]:
    """(fragment, offset, text) of each script the catalog installs: the
    `printf` scripts steps write, and string arrays that start with `#!`."""
    units = []
    for fragment in fragments:
        for base, text in written_scripts(fragment.text):
            units.append((fragment, base, text))
        if fragment.text.startswith("#!") and "\n" in fragment.text:
            units.append((fragment, 0, fragment.text))
    return units


# --------------------------------------------------------------------------
# The catalog.

HAND_ROOT_COMMAND = re.compile(
    r">\s*\"?\$\{?out\}?/bin/([A-Za-z0-9_.+-]+)")

# Copies and links the check refuses, accepted as they are: (file,
# step_digest of the step's Nim source and shell text, the command) -> why. An entry
# holds only while every byte of its step is unchanged; any edit to the step
# brings its findings back for review.
_GCC_SYSROOT = ("gcc/repro.nim", "e3446294df68e0b306cc8715efb536de"
                "956239618fe5bcb6319251e65ca3d60c")
_GCC_RUNTIMES = ("gcc/repro.nim", "0d2bad0d7a301e407190fd666d8295c5"
                 "e50a8969ecb22eedd03590937a47e973")
_NSS_BUILD = ("nss/repro.nim", "5320065593e778f5b0b74eefc388da56"
              "a4ff8515edce19038692e3e42a52a1f6")
_NIM_FORK_TREE = ("nim-fork/repro.nim", "85a7a776b17dd6cc062c8be83a3bb24d"
                  "de4859a3519602e09bec1f5e73f051ae")
_PERL_MODULE_STEPS = ("perl_module_support.nim",
                      "818c414ae7ca4ac6c4cba07930996fde"
                      "7257bc597a712652366def19dc568eaf")
_REBUILD = ("guarding it changes the step's action identity and so rebuilds "
            "the whole package")
EXEMPT_COPIES: dict[tuple[str, str, str], str] = {
    _GCC_SYSROOT + ("ln -sfn $glibc_include $bootstrap_sysroot/usr/include",):
        "the bootstrap sysroot links the build compiler's libc headers; "
        + _REBUILD,
    _GCC_SYSROOT + ("ln -sfn $glibc_lib $bootstrap_sysroot/lib",):
        "the bootstrap sysroot links the build compiler's libc; " + _REBUILD,
    _GCC_SYSROOT + ("ln -sfn $glibc_lib $bootstrap_sysroot/lib64",):
        "the bootstrap sysroot links the build compiler's libc; " + _REBUILD,
    _GCC_SYSROOT + ("ln -sfn $glibc_lib $bootstrap_sysroot/usr/lib",):
        "the bootstrap sysroot links the build compiler's libc; " + _REBUILD,
    _GCC_RUNTIMES + ("ln -sfn $bootstrap_include "
                     "$out/include/bootstrap-libc",):
        "publishes the bootstrap sysroot's libc headers; " + _REBUILD,
    _GCC_RUNTIMES + ("ln -s $runtime $out/lib/$name",):
        "publishes the bootstrap sysroot's libc runtime files; " + _REBUILD,
    _NIM_FORK_TREE + ("cp -a " + NIM_LITERAL + "/. " + NIM_LITERAL + "/",):
        "the quoted path ends in a fixed archive name, so it cannot be "
        "empty; " + _REBUILD,
    _PERL_MODULE_STEPS + ('export PERL5LIB="$perl_search_path"',):
        "the CPAN steps' PERL5LIB comes from their Perl module dependencies' "
        "commands, checked at run time by perlModuleDepsCommand before use: "
        "each command is resolved with readlink -f to <prefix>/bin, and every "
        "entry it prints must be absolute, non-empty, free of ':' and "
        "newlines, and an existing directory whose physical path lies under "
        "that prefix, or the step stops naming the command; the inherited "
        "PERL5LIB's empty entries are dropped",
    _NSS_BUILD + ('ln -sf "$(command -v python3)" .repro-build-bin/python',):
        "a build-time `python` name for upstream's build.sh, in the build "
        "tree only; " + _REBUILD,
}


def step_digest(source: str, fragment: Fragment) -> str:
    """sha256 of the Nim source lines a step is written on, and of the shell
    text they emit: it changes with any edit to the step's spelling."""
    lines = [line for _, line in fragment.pieces] or [0]
    nim = "\n".join(source.split("\n")[min(lines) - 1:max(lines)])
    return hashlib.sha256((nim + "\0" + fragment.text).encode()).hexdigest()


def exemption(relative: str, source: str, fragment: Fragment,
              command: str) -> str | None:
    return EXEMPT_COPIES.get(
        (relative, step_digest(source, fragment), command))


def launcher_statement_lines(source: str) -> set[int]:
    """The lines of each Nim statement that builds a script starting with
    `#!` (a launcher the package installs), as a string or as an array of
    lines, possibly joined with procs' lines: `@["#!/bin/sh"] & ...`."""
    lines = source.split("\n")

    def indent(text: str) -> int:
        return len(text) - len(text.lstrip())

    found: set[int] = set()
    for index, text in enumerate(lines):
        at = text.find('"#!')
        if at < 0:
            continue
        start = index
        if "=" not in text[:at]:
            while start > 0 and (not lines[start].strip() or
                                 indent(lines[start]) >= indent(text)):
                start -= 1
        level = indent(lines[start])
        end = start + 1
        while end < len(lines) and (not lines[end].strip() or
                                    indent(lines[end]) > level):
            end += 1
        if any(re.search(r"\bshell\b", line) for line in lines[start:end]):
            continue  # holds a build step, not only a script it installs
        found.update(range(start + 1, end + 1))  # 1-based
    return found


def nim_files(root: Path) -> list[Path]:
    return sorted(
        path for path in root.rglob("*.nim")
        if not path.name.startswith("test_") and
        "fixture" not in path.name)


def recipe_fragments(source: str) -> tuple[list[Fragment],
                                            list[tuple[int, str]]]:
    """The shell texts of a file, with each `pythonModuleRootCopy` call
    expanded (its span recorded in `Fragment.spans`), and the calls that
    could not be expanded."""
    expanded, problems = expand_copy_helpers(source, nim_constants(source))
    literals = literal_path_names(expanded)
    quoters = set(SHELL_QUOTERS) | single_quote_procs(expanded)
    fragments = nim_fragments(expanded, nim_constants(expanded), literals,
                              quoters)
    for fragment in fragments:
        fragment.spans = fragment_spans(fragment)
    return fragments, problems


def engine_text(text: str) -> str:
    """`text` with the engine's placeholders (`$out`, `${out}`, ...) as the
    literal paths they become, at the same offsets."""
    for placeholder, literal in ENGINE_PLACEHOLDERS:
        name = placeholder[1:]
        text = re.sub(r"\$\{" + name + r"\}",
                      lambda m, lit=literal: lit + "/" * 2, text)
        text = re.sub(re.escape(placeholder) + r"(?![A-Za-z0-9_])",
                      literal, text)
    return text


def command_text(text: str, offset: int) -> str:
    """The command of `text` that starts at `offset`, through its end."""
    for command in shell_commands(text, markers=True):
        if command.offset == offset:
            return " ".join(command.words)
    return ""


def check_module_roots(root: Path) -> list[str]:
    """Findings, as `<path>:<line>: <message>`, relative to `root`."""
    sources = {path: path.read_text(encoding="utf-8-sig")
               for path in nim_files(root)}
    failures = []
    for path, source in sources.items():
        relative = path.relative_to(root).as_posix()
        seen = set()
        fragments, problems = recipe_fragments(source)
        for line, message in problems:
            failures.append(f"{relative}:{line}: {message} (SEC-755)")
        if relative != COPY_HELPER_FILE:
            for match in HELPER_DEFINITION.finditer(source):
                line = source.count("\n", 0, match.start()) + 1
                failures.append(
                    f"{relative}:{line}: `{COPY_HELPER}` defined outside "
                    f"{COPY_HELPER_FILE} (SEC-755)")
        arrays = joined_arrays(fragments)
        launcher_lines = launcher_statement_lines(source)
        units = launcher_scripts(fragments + arrays)
        for fragment in fragments:
            units.append((fragment, -1, fragment.text))
        for fragment, base, text in units:
            # A line of a launcher statement (`@["#!/bin/sh"] & procs() &
            # @[...]`) is a launcher line, whether or not it `exec`s.
            in_launcher = bool(fragment.pieces) and all(
                line in launcher_lines for _, line in fragment.pieces)
            launcher = base >= 0 or in_launcher
            found = python_without_p(text, exec_only=not launcher)
            found += caller_path_findings(text, exports_only=not launcher)
            if launcher:
                found += entry_script_findings(text)
            else:
                found += shipped_python_installs(text)
            for finding in found:
                base = max(base, 0)
                line = fragment.line_at(base)
                key = (line, finding.form)
                if key not in seen:
                    seen.add(key)
                    failures.append(
                        f"{relative}:{line}: launcher: {finding.form} "
                        "(SEC-755, SEC-763)")
        for fragment in fragments + arrays:
            text = engine_text(fragment.text)
            # An installed launcher runs after the build, not as a step of
            # it; the SEC-763 and launcher rules read it instead.
            launcher = bool(fragment.pieces) and all(
                line in launcher_lines for _, line in fragment.pieces)
            copies = [] if launcher or relative == COPY_HELPER_FILE \
                else CopyAnalyzer(fragment.spans).run(text)
            for finding in copies:
                if exemption(relative, source, fragment,
                             command_text(fragment.text, finding.offset)):
                    continue
                line = fragment.line_at(finding.offset)
                key = (line, finding.form)
                if key in seen:
                    continue
                seen.add(key)
                failures.append(
                    f"{relative}:{line}: {finding.form}; copy from paths the "
                    f"step writes, or through {COPY_HELPER} (SEC-755)")
            roots = RootUseAnalyzer()
            units = [(0, fragment.text)] + written_scripts(fragment.text)
            for base, unit in units:
                for finding in roots.run(unit):
                    line = fragment.line_at(base + (
                        finding.offset if base == 0 else 0))
                    key = (line, finding.form)
                    if key in seen:
                        continue
                    seen.add(key)
                    failures.append(
                        f"{relative}:{line}: {finding.form} (SEC-763)")
            if MODULE_TREE in fragment.text and "pwd" in fragment.text:
                for match in HAND_ROOT_COMMAND.finditer(fragment.text):
                    line = fragment.line_at(match.start())
                    failures.append(
                        f"{relative}:{line}: module-root command "
                        f"`{match[1]}` written by hand; write it with "
                        f"{ROOT_HELPER} (SEC-755)")
    return failures

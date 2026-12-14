"""Find copies from a directory a dependency's command printed (SEC-755).

Several catalog recipes assemble a tree from the module roots of other
recipes: they run a dependency's command, which prints a directory, and copy
from it. Such a copy is accepted only behind the module-root guard that
`packages/source/python_module_root_guard.nim` emits: the dependency's command
is resolved to its installed prefix, and the printed directory must be
non-empty, not `/`, and, as a physical path, that prefix's
`share/python-modules`; otherwise the step exits before copying.

The check works on the shell text the recipes emit, not on how it is spelled
in Nim. Each `.nim` file's string literals are joined the way the `&`
operator joins them (constants and `let` strings of the same file are
substituted where an expression names them), and the result is read as
shell: assignments, `for`, `read` and `cd` carry a printed root from the
command substitution that produced it to the command that copies from it
(`cp`, `rsync`, `install`, `mv`, `ln`, `ditto`, `tar`, `cpio`, `pax`, `find
-exec`, `xargs`, a Python `shutil` call, or a nested `sh -c` script).

A third rule (SEC-763) follows a directory a script computes from its own
path (`$0`): it fails where the script uses one without stopping when the
computation comes back empty (`launcher_root.nim` emits the checked form),
and where a search path such as `PYTHONPATH` can get an empty element.

A fourth rule (SEC-755, SEC-763) keeps the working directory, and a
script's own directory, off the module path of what the catalog installs:
it fails a launcher that runs Python without `-P` or `-I`, a Python entry
script whose `#!` line passes neither, a step that installs a `.py` file of
the package as a command in bin, sbin or libexec, and a launcher that
passes the caller's search path on with its empty entries (launcher_root.nim
`searchPathLines` drops them). It reads launchers in recipes and in shared
helper modules beside them alike; where a helper assembles a script from
procs, only its literal lines are visible here, and the helper's users'
recipe tests run the emitted script.

A second rule keeps every module-root command on the shared helper
(`pythonModuleRootCommands` in `packages/source/python_module_root.nim`)
instead of a hand-written script that prints its tree.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
import re


GUARD_HELPER = "pythonModuleRootGuard"
ROOT_HELPER = "pythonModuleRootCommands"
MODULE_TREE = "share/python-modules"
PLACEHOLDER = "\x00"

# Commands that print something other than a package's location. A
# substitution of one of these is not a dependency-printed root even when
# the recipe declares the tool.
NOT_ROOT_PRINTERS = frozenset("""
    awk basename cat command cut date dirname echo env expr find getconf grep
    head id ls mktemp nproc printf pwd readlink realpath sed seq sha256sum
    sha512sum sort stat tail test tr true false uname wc which whoami xargs
    sh bash
""".split())

COPY_COMMANDS = frozenset(
    "cp rsync install mv ln ditto gcp ginstall".split())
ARCHIVE_COMMANDS = frozenset("tar bsdtar gtar pax".split())
RESERVED = frozenset(
    "! { } ( do done then else elif fi if while until esac time".split())
OPTIONS_WITH_VALUES = {
    "cp": {"-t", "-S", "--target-directory", "--suffix"},
    "gcp": {"-t", "-S", "--target-directory", "--suffix"},
    "mv": {"-t", "-S", "--target-directory", "--suffix"},
    "ln": {"-t", "-S", "--target-directory", "--suffix"},
    "install": {"-t", "-m", "-o", "-g", "-S", "--target-directory",
                "--mode", "--owner", "--group", "--suffix"},
    "ginstall": {"-t", "-m", "-o", "-g", "-S", "--target-directory"},
    "rsync": {"-e", "--exclude", "--include", "--filter", "-f", "--chmod",
              "--rsh", "--files-from", "--exclude-from", "--include-from"},
    "ditto": set(),
}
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


def nim_fragments(source: str, constants: dict[str, str] | None = None
                  ) -> list[Fragment]:
    """Every string expression of a Nim file, joined across `&`.

    An identifier operand that names one of `constants` contributes its
    value; any other non-literal operand contributes a placeholder.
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
                    frag.add(constants.get(history[-1][1], PLACEHOLDER),
                             line)
                    open_[depth] = frag
                    expect[depth], after[depth] = True, False
        elif kind == "OP" and value == "$" and expect.get(depth):
            pass  # Nim's `$` on an operand
        elif kind == "IDENT" and expect.get(depth) and depth in open_:
            if nxt[1] not in (".", "(", "[") and value in constants:
                open_[depth].add(constants[value], line)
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


def shell_commands(text: str) -> list[Command]:
    """Splits shell text into simple commands, keeping each word raw."""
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
# Taint: which variables hold a printed root, and whether it was checked.

@dataclass
class Taint:
    origin: str           # the command word that printed it
    guarded: bool = False


@dataclass
class State:
    vars: dict[str, Taint] = field(default_factory=dict)
    cwd: Taint | None = None
    command_of: dict[str, tuple[str, int]] = field(default_factory=dict)
    real_of: dict[str, tuple[str, int]] = field(default_factory=dict)
    prefix_of: dict[str, tuple[str, int]] = field(default_factory=dict)
    nonempty: dict[str, int] = field(default_factory=dict)
    not_root: dict[str, int] = field(default_factory=dict)
    physical_of: dict[str, tuple[str, int]] = field(default_factory=dict)

    def copy(self) -> "State":
        return State(dict(self.vars), self.cwd, dict(self.command_of),
                     dict(self.real_of), dict(self.prefix_of),
                     dict(self.nonempty), dict(self.not_root),
                     dict(self.physical_of))

    def forget(self, name: str) -> None:
        for table in (self.vars, self.command_of, self.real_of,
                      self.prefix_of, self.nonempty, self.not_root,
                      self.physical_of):
            table.pop(name, None)


@dataclass
class Finding:
    offset: int
    form: str


class Analyzer:
    def __init__(self, printers: set[str]):
        self.printers = printers

    # A substitution's command word is a dependency's printed root when it
    # is a shell variable (a loop over dependency names), or a command the
    # recipe or the catalog knows prints a root.
    def printer_word(self, inner: str) -> str | None:
        commands = shell_commands(inner)
        if not commands:
            return None
        words = strip_reserved(commands[0].words)
        while words and ASSIGNMENT.match(words[0]):
            words = words[1:]
        if not words:
            return None
        head = words[0]
        if head in ("command", "builtin", "exec") and len(words) > 1 and \
                not words[1].startswith("-"):
            head = words[1]
        bare = unquote(head)
        if PLACEHOLDER in head:
            return None
        if re.fullmatch(r'"?\$\{?[A-Za-z_][A-Za-z0-9_]*\}?"?', head):
            return bare
        if bare in NOT_ROOT_PRINTERS:
            return None
        if bare in self.printers:
            return bare
        return None

    def word_taint(self, word: str, state: State) -> Taint | None:
        """The printed root a word carries, if any (inline or by variable)."""
        for inner in substitutions(word):
            origin = self.printer_word(inner)
            if origin is not None:
                return Taint(origin)
        for name in var_refs(word):
            if name in state.vars:
                return state.vars[name]
        for inner in substitutions(word):
            # `$(cd "$root" && pwd)` and the like carry the root along.
            for command in shell_commands(inner):
                for inner_word in command.words:
                    taint = self.word_taint(inner_word, state)
                    if taint is not None:
                        return taint
        return None

    def inline(self, word: str) -> bool:
        return any(self.printer_word(inner) is not None
                   for inner in substitutions(word))

    def run(self, text: str, state: State | None = None,
            base: int = 0) -> list[Finding]:
        state = state or State()
        findings: list[Finding] = []
        commands = shell_commands(text)
        chain = 0
        pipeline: list[Command] = []
        for index, command in enumerate(commands):
            if command.starts_list:
                chain += 1
            offset = base + command.offset
            # Substitutions run in a subshell: look inside them for copies.
            for word in command.words:
                for inner in substitutions(word):
                    findings += self.run(inner, state.copy(), offset)
            words = strip_reserved(command.words)
            if not words:
                pipeline = [] if command.op != "|" else pipeline
                continue
            pipeline.append(command)
            self.step(words, command, commands, index, chain, state,
                      pipeline, findings, offset)
            if command.op != "|":
                pipeline = []
        return findings

    # ---- one simple command

    def assign(self, name: str, value: str, state: State, chain: int,
               offset: int) -> None:
        inners = substitutions(value)
        state.forget(name)
        if len(inners) == 1 and value.strip('"') == "$(" + inners[0] + ")":
            inner_cmds = shell_commands(inners[0])
            first = strip_reserved(inner_cmds[0].words) if inner_cmds else []
            while first and ASSIGNMENT.match(first[0]):
                first = first[1:]
            if first[:2] == ["command", "-v"] and len(first) == 3:
                state.command_of[name] = (unquote(first[2]), chain)
                return
            if first and first[0] in ("readlink", "realpath"):
                args = [w for w in first[1:] if w != "--"]
                flags = [w for w in args if w.startswith("-")]
                rest = [w for w in args if not w.startswith("-")]
                if (first[0] == "realpath" or "-f" in flags) and \
                        len(rest) == 1:
                    ref = var_refs(rest[0])
                    if len(ref) == 1:
                        source = ref.pop()
                        if source in state.command_of:
                            state.real_of[name] = (
                                state.command_of[source][0], chain)
                            return
            # X=$(CDPATH= cd -P -- "$V" && pwd -P)
            if len(inner_cmds) == 2:
                cd = strip_reserved(inner_cmds[0].words)
                while cd and ASSIGNMENT.match(cd[0]):
                    cd = cd[1:]
                pwd = inner_cmds[1].words
                if cd[:2] == ["cd", "-P"] and inner_cmds[0].op == "&&" and \
                        pwd == ["pwd", "-P"]:
                    target = [w for w in cd[2:] if w != "--"]
                    if len(target) == 1 and \
                            re.fullmatch(r'"\$\{?(\w+)\}?"', target[0]):
                        source = var_refs(target[0]).pop()
                        if source in state.vars:
                            state.physical_of[name] = (source, chain)
                            state.vars[name] = Taint(
                                state.vars[source].origin,
                                state.vars[source].guarded)
                            return
        prefix = re.fullmatch(r'"?\$\{(\w+)%/\*/\*\}"?', value)
        if prefix and prefix[1] in state.real_of:
            state.prefix_of[name] = (state.real_of[prefix[1]][0], chain)
            return
        taint = self.word_taint(value, state)
        if taint is not None:
            state.vars[name] = Taint(taint.origin, taint.guarded)

    def test(self, words: list[str], command: Command,
             commands: list[Command], index: int, chain: int,
             state: State) -> None:
        if words[0] == "[" and words[-1] == "]":
            body = words[1:-1]
        elif words[0] == "test":
            body = words[1:]
        else:
            return
        refs = [var_refs(w) for w in body]
        if len(body) == 2 and body[0] == "-n" and \
                re.fullmatch(r'"\$\{?\w+\}?"', body[1]):
            state.nonempty[refs[1].pop()] = chain
        elif len(body) == 3 and body[1] == "!=" and unquote(body[2]) == "/" \
                and re.fullmatch(r'"\$\{?\w+\}?"', body[0]):
            state.not_root[refs[0].pop()] = chain
        elif len(body) == 3 and body[1] in ("=", "==") and \
                re.fullmatch(r'"\$\{?\w+\}?"', body[0]):
            physical = refs[0].pop()
            match = re.fullmatch(r'"\$\{?(\w+)\}?/' + re.escape(MODULE_TREE)
                                 + r'/?"', body[2])
            if not match or physical not in state.physical_of:
                return
            root, _ = state.physical_of[physical]
            prefix_var = match[1]
            if prefix_var not in state.prefix_of or root not in state.vars:
                return
            origin = state.vars[root].origin
            facts = [state.physical_of[physical][1],
                     state.prefix_of[prefix_var][1],
                     state.nonempty.get(root), state.not_root.get(root)]
            if state.prefix_of[prefix_var][0] != origin or \
                    any(f != chain for f in facts):
                return
            # The checks must stop the step when they fail.
            if command.op != "||" or not self.exits(commands, index + 1):
                return
            for name in (root, physical):
                state.vars[name] = Taint(origin, guarded=True)

    @staticmethod
    def exits(commands: list[Command], index: int) -> bool:
        """Whether the commands from `index` print at most a diagnostic
        and then leave the step."""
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

    def step(self, words: list[str], command: Command,
             commands: list[Command], index: int, chain: int, state: State,
             pipeline: list[Command], findings: list[Finding],
             offset: int) -> None:
        # Leading assignments (and `export`/`local`/`readonly` ones).
        if words[0] in ("export", "local", "readonly", "declare",
                        "typeset"):
            for word in words[1:]:
                match = ASSIGNMENT.match(word)
                if match:
                    self.assign(match[1], match[2], state, chain, offset)
            return
        while words and ASSIGNMENT.match(words[0]):
            match = ASSIGNMENT.match(words[0])
            self.assign(match[1], match[2], state, chain, offset)
            words = words[1:]
        if not words:
            return
        head = unquote(words[0])
        if head == "for" and len(words) >= 2:
            name = words[1]
            state.forget(name)
            items = words[3:] if len(words) > 2 and words[2] == "in" else []
            for item in items:
                taint = self.word_taint(item, state)
                if taint is not None:
                    state.vars[name] = Taint(taint.origin, False)
            return
        if head == "read":
            self.read(words, pipeline, state)
            return
        if head in ("cd", "pushd"):
            args = [w for w in words[1:] if not w.startswith("-")]
            target = args[0] if args else ""
            taint = self.word_taint(target, state) if target else None
            state.cwd = taint
            return
        if head in ("[", "test"):
            self.test(words, command, commands, index, chain, state)
            return
        self.copies(head, words, state, pipeline, findings, offset)

    def read(self, words: list[str], pipeline: list[Command],
             state: State) -> None:
        names, source = [], None
        args = words[1:]
        i = 0
        while i < len(args):
            arg = args[i]
            if arg in ("<<<", "<"):
                if i + 1 < len(args):
                    source = self.word_taint(args[i + 1], state)
                i += 2
                continue
            if arg.startswith("-"):
                i += 2 if arg in ("-d", "-n", "-N", "-p", "-t", "-u") else 1
                continue
            names.append(arg)
            i += 1
        if source is None and len(pipeline) > 1:
            source = self.pipe_taint(pipeline[:-1], state)
        for name in names:
            state.forget(name)
            if source is not None:
                state.vars[name] = Taint(source.origin, False)

    def pipe_taint(self, upstream: list[Command], state: State
                   ) -> Taint | None:
        """What an upstream pipeline writes, if it is a printed root."""
        for command in upstream:
            words = strip_reserved(command.words)
            while words and ASSIGNMENT.match(words[0]):
                words = words[1:]
            if not words:
                continue
            inner = " ".join(words)
            origin = self.printer_word(inner)
            if origin is not None:
                return Taint(origin)
            if unquote(words[0]) in ("echo", "printf", "cat"):
                for word in words[1:]:
                    taint = self.word_taint(word, state)
                    if taint is not None:
                        return taint
            if unquote(words[0]) == "find":
                taint = self.find_taint(words, state)
                if taint is not None:
                    return taint
        return None

    def find_taint(self, words: list[str], state: State) -> Taint | None:
        for word in words[1:]:
            if word.startswith("-") or word in ("(", "!"):
                break
            taint = self.word_taint(word, state)
            if taint is not None:
                return taint
            if state.cwd is not None and not self.absolute(word):
                return state.cwd
        if len(words) == 1 or words[1].startswith("-"):
            return state.cwd  # `find` with no path searches `.`
        return None

    @staticmethod
    def absolute(word: str) -> bool:
        bare = unquote(word)
        return bare.startswith("/") or bare.startswith("$") or \
            bare.startswith("~")

    def flag(self, taint: Taint | None, findings: list[Finding],
             offset: int, form: str, inline: bool = False) -> None:
        if taint is None:
            return
        if inline or not taint.guarded:
            findings.append(Finding(offset, form))

    def source_check(self, cmd: str, word: str, state: State,
                     findings: list[Finding], offset: int,
                     relative_from_cwd: bool = True) -> None:
        if self.inline(word):
            findings.append(Finding(
                offset, f"`{cmd}` from an inline module-root command"))
            return
        taint = self.word_taint(word, state)
        if taint is not None:
            self.flag(taint, findings, offset,
                      f"`{cmd}` from a module root held in a variable")
        elif relative_from_cwd and state.cwd is not None and \
                not self.absolute(word):
            self.flag(state.cwd, findings, offset,
                      f"`{cmd}` of a relative path after `cd` into a "
                      "module root")

    def copies(self, head: str, words: list[str], state: State,
               pipeline: list[Command], findings: list[Finding],
               offset: int) -> None:
        base = head.rsplit("/", 1)[-1]
        if base in COPY_COMMANDS:
            for word in self.copy_sources(base, words[1:]):
                self.source_check(base, word, state, findings, offset)
        elif base in ARCHIVE_COMMANDS:
            self.archive(base, words, state, findings, offset)
        elif base == "cpio":
            upstream = self.pipe_taint(pipeline[:-1], state) \
                if len(pipeline) > 1 else None
            if upstream is None and len(pipeline) > 1:
                upstream = state.cwd
            if upstream is None and len(pipeline) <= 1:
                upstream = state.cwd
            self.flag(upstream, findings, offset,
                      "`cpio` of a module root")
        elif base == "xargs":
            rest = words[1:]
            while rest and rest[0].startswith("-"):
                rest = rest[2:] if rest[0] in ("-I", "-n", "-P", "-L",
                                               "-d", "-E", "-s") else rest[1:]
            if rest and unquote(rest[0]).rsplit("/", 1)[-1] in \
                    COPY_COMMANDS | ARCHIVE_COMMANDS | {"cpio"}:
                upstream = self.pipe_taint(pipeline[:-1], state) \
                    if len(pipeline) > 1 else None
                self.flag(upstream, findings, offset,
                          f"`xargs {unquote(rest[0])}` fed a module root")
                self.copies(unquote(rest[0]), rest, state, [], findings,
                            offset)
        elif base == "find":
            if any(w in ("-exec", "-execdir", "-ok") for w in words):
                after = words[words.index(next(
                    w for w in words if w in ("-exec", "-execdir", "-ok"))) +
                    1:]
                if after and unquote(after[0]).rsplit("/", 1)[-1] in \
                        COPY_COMMANDS | ARCHIVE_COMMANDS | {"cpio", "sh",
                                                            "bash"}:
                    self.flag(self.find_taint(words, state), findings,
                              offset, "`find -exec` copying a module root")
        elif base in ("python", "python3") or base.startswith("python3."):
            text = " ".join(unquote(w) for w in words[1:])
            if re.search(r"\bshutil\b|copytree|copy2|copyfile", text):
                for word in words[1:]:
                    self.source_check(base + " shutil", word, state,
                                      findings, offset,
                                      relative_from_cwd=False)
        elif base in ("sh", "bash", "dash") and "-c" in words:
            position = words.index("-c")
            if position + 1 < len(words):
                script = unquote(words[position + 1])
                findings += [Finding(offset, f.form) for f in
                             self.run(script, state.copy())]

    @staticmethod
    def copy_sources(cmd: str, args: list[str]) -> list[str]:
        with_values = OPTIONS_WITH_VALUES.get(cmd, set())
        operands, target_given, i = [], False, 0
        while i < len(args):
            arg = args[i]
            bare = unquote(arg)
            if bare == "--":
                operands += args[i + 1:]
                break
            if bare.startswith("-") and len(bare) > 1:
                name = bare.split("=", 1)[0]
                if name in ("-t", "--target-directory"):
                    target_given = True
                if name in with_values and "=" not in bare:
                    i += 2
                    continue
                i += 1
                continue
            if bare in ("<", ">", ">>", "2>", "2>&1", ">&2"):
                i += 2
                continue
            operands.append(arg)
            i += 1
        if target_given:
            return operands
        return operands[:-1] if len(operands) > 1 else operands

    def archive(self, cmd: str, words: list[str], state: State,
                findings: list[Finding], offset: int) -> None:
        args = words[1:]
        create = False
        directory = None
        operands = []
        i = 0
        while i < len(args):
            arg = args[i]
            bare = unquote(arg)
            if bare in ("-C", "--directory") and i + 1 < len(args):
                directory = args[i + 1]
                i += 2
                continue
            if bare.startswith("--directory="):
                directory = arg.split("=", 1)[1]
            elif bare.startswith("-C") and len(bare) > 2:
                directory = arg[2:] if arg.startswith("-C") else arg
            elif bare in ("--create", "-c") or (
                    i == 0 and not bare.startswith("-") and "c" in bare) or (
                    bare.startswith("-") and not bare.startswith("--") and
                    "c" in bare[1:]):
                create = True
                if bare.startswith("-") and bare.endswith("f") and \
                        i + 1 < len(args):
                    i += 2
                    continue
                if i == 0 and "f" in bare and i + 1 < len(args):
                    i += 2
                    continue
            elif bare in ("-f", "--file") or (
                    bare.startswith("-") and not bare.startswith("--") and
                    bare.endswith("f")):
                i += 2
                continue
            elif cmd == "pax" and bare == "-w":
                create = True
            elif not bare.startswith("-"):
                operands.append(arg)
            i += 1
        if directory is not None:
            if self.inline(directory):
                findings.append(Finding(
                    offset, f"`{cmd} -C` into an inline module-root command"))
            else:
                taint = self.word_taint(directory, state)
                self.flag(taint, findings, offset,
                          f"`{cmd} -C` into a module root")
        if create or cmd == "pax":
            for word in operands:
                self.source_check(cmd, word, state, findings, offset)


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
                return Analyzer.exits(commands, index + 1)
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


def written_scripts(text: str) -> list[tuple[int, str]]:
    """Scripts a step writes with `printf ... > file`: (offset, text)."""
    scripts = []
    for command in shell_commands(text):
        words = strip_reserved(command.words)
        if not words or unquote(words[0]) != "printf" or ">" not in words:
            continue
        args = words[1:words.index(">")]
        if not args:
            continue
        form = unquote(args[0])
        values = [unquote(arg) for arg in args[1:]]
        if form == "%s\\n":
            body = "\n".join(values)
        else:
            body = form.replace("\\n", "\n").replace("\\t", "\t") \
                .replace("%%", "%").replace("\\\\", "\\")
        if body.startswith("#!") or FROM_ZERO.search(body):
            scripts.append((command.offset, body))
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

PYTHON = re.compile(r"(?:.*/)?python(?:3(?:\.\d+)?)?")


def python_without_p(script: str, exec_only: bool = False
                     ) -> list[Finding]:
    """Python runs in `script` without -P or -I. With `exec_only`, only
    those a script hands itself over to with `exec`: a launcher line seen
    on its own, outside its script."""
    findings = []
    for command in shell_commands(script):
        words = strip_reserved(command.words)
        while words and ASSIGNMENT.match(words[0]):
            words = words[1:]
        if exec_only and (not words or unquote(words[0]) != "exec"):
            continue
        while words and unquote(words[0]) in ("exec", "command", "env",
                                              "nice"):
            words = words[1:]
            while words and (ASSIGNMENT.match(words[0]) or
                             unquote(words[0]).startswith("-")):
                words = words[1:]
        if not words or not PYTHON.fullmatch(unquote(words[0])):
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
                command.offset, f"`{unquote(words[0])}` run without -P or -I"))
    return findings


PYTHON_SHEBANG = re.compile(
    r"#!\s*(?:\S*/)?(?:env\s+(?:-S\s+)?)?python(?:3(?:\.\d+)?)?(?P<rest>(?:\s.*)?)$")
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


def root_printers(sources: dict[Path, str]) -> set[str]:
    """Commands of the catalog that print a module root."""
    printers = set()
    for source in sources.values():
        for match in re.finditer(ROOT_HELPER + r'\(\s*"([^"]+)"', source):
            printers.add(match[1])
        for fragment in nim_strings(source):
            if MODULE_TREE in fragment.text and "pwd" in fragment.text:
                for match in HAND_ROOT_COMMAND.finditer(fragment.text):
                    printers.add(match[1])
    return printers


def nim_files(root: Path) -> list[Path]:
    return sorted(
        path for path in root.rglob("*.nim")
        if not path.name.startswith("test_") and
        "fixture" not in path.name)


def check_module_roots(root: Path) -> list[str]:
    """Findings, as `<path>:<line>: <message>`, relative to `root`."""
    sources = {path: path.read_text(encoding="utf-8-sig")
               for path in nim_files(root)}
    printers = root_printers(sources)
    failures = []
    for path, source in sources.items():
        relative = path.relative_to(root).as_posix()
        analyzer = Analyzer(printers)
        seen = set()
        fragments = nim_strings(source)
        arrays = joined_arrays(fragments)
        units = launcher_scripts(fragments + arrays)
        for fragment in fragments:
            units.append((fragment, -1, fragment.text))
        for fragment, base, text in units:
            launcher = base >= 0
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
            for finding in analyzer.run(fragment.text):
                line = fragment.line_at(finding.offset)
                key = (line, finding.form)
                if key in seen:
                    continue
                seen.add(key)
                failures.append(
                    f"{relative}:{line}: {finding.form}; copy it behind "
                    f"{GUARD_HELPER} (SEC-755)")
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

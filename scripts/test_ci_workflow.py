"""This repository's pull requests into its mainline are gated by its own CI.

repro-workspace policy (metacraft-dev-guidelines `repo-requirements.md` §5)
says every repository carries `.github/workflows/ci.yml`, triggered by pushes
to and pull requests into the repository-class mainline, and that no workflow
triggers on the `agents` integration branch, whose gate is the local
pre-commit check set. This repository had no workflow at all, so a pull
request into `dev` reported "no checks" and was merged on the author's local
verification alone.

The test reads the committed files, not a model of them:

* `.github/workflows/ci.yml` exists, runs on `pull_request` into `dev` and on
  `push` to `dev`, and names `agents` in no trigger;
* its steps run the gates the pre-commit hook runs here (`repro lint`, see
  `.pre-commit-config.yaml`) and the `test` collection (`repro test`);
* `.github/sibling-repos` names every sibling checkout `config.nims` puts on
  the compile path, because `clone-siblings` clones only what that file
  lists and a missing sibling makes every recipe compile fail;
* the `pinned:` block of `repro.nim` names the same siblings, because
  `repro lock refresh` pins exactly what it names;
* each bare entry there is pinned by the committed `repro.lock`, which is
  what `clone-siblings` resolves a bare name from (it refuses a name the
  lock does not pin), and each `name=rev` / `name!=rev` entry names a full
  commit id.

No YAML library is available to the catalog's `python3`, so the workflow is
read with the same small line-oriented reader reprobuild-test-adapters uses
for its own workflow check: only the keys this test needs, at the
indentation GitHub's documented workflow layout puts them
(https://docs.github.com/actions/writing-workflows/workflow-syntax-for-github-actions).
`self_check` below feeds it a workflow that triggers on `agents`, one with no
pull-request trigger and one that skips the lint gate, and requires each to
be refused, so a reader that matched nothing cannot pass.
"""

from pathlib import Path
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / ".github" / "workflows" / "ci.yml"
SIBLINGS = ROOT / ".github" / "sibling-repos"
CONFIG_NIMS = ROOT / "config.nims"
LOCK = ROOT / "repro.lock"
RECIPE = ROOT / "repro.nim"
MAINLINE = "dev"
FULL_SHA = re.compile(r"^[0-9a-f]{40}$")


def indent_of(line):
    return len(line) - len(line.lstrip(" "))


def meaningful(lines):
    """Lines that carry YAML structure: not blank, not a whole-line comment."""
    return [l for l in lines if l.strip() and not l.lstrip().startswith("#")]


def block(lines, start):
    """The lines indented under `lines[start]`, up to the next sibling key."""
    base = indent_of(lines[start])
    out = []
    for line in lines[start + 1:]:
        if line.strip() and not line.lstrip().startswith("#") \
                and indent_of(line) <= base:
            break
        out.append(line)
    return out


def strip_comment(value):
    return re.sub(r"\s+#.*$", "", value).strip()


def flow_list(value):
    value = strip_comment(value)
    if value.startswith("[") and value.endswith("]"):
        return [v.strip().strip("'\"") for v in value[1:-1].split(",") if v.strip()]
    return [value.strip("'\"")] if value else []


def triggers(text):
    """Map each event under the top-level `on:` key to its `branches` list
    (None when the event has no branch filter)."""
    lines = text.splitlines()
    on_index = next((i for i, l in enumerate(lines)
                     if re.match(r"^(on|\"on\"|'on'):\s*(#.*)?$", l)), None)
    if on_index is None:
        raise AssertionError("ci.yml has no top-level block `on:` key")
    events = {}
    body = meaningful(block(lines, on_index))
    if not body:
        return events
    event_indent = indent_of(body[0])
    current = None
    for i, line in enumerate(body):
        if indent_of(line) == event_indent:
            current = line.strip().split(":", 1)[0]
            events[current] = None
        elif current is not None:
            m = re.match(r"^\s*branches:\s*(.*)$", line)
            if m:
                value = m.group(1)
                if strip_comment(value):
                    events[current] = flow_list(value)
                else:
                    items = []
                    for item in body[i + 1:]:
                        im = re.match(r"^\s*-\s*(.+)$", item)
                        if not im or indent_of(item) <= indent_of(line) - 2:
                            break
                        items.append(strip_comment(im.group(1)).strip("'\""))
                    events[current] = items
    return events


def run_scripts(text):
    """The shell text of every `run:` step, block scalars included."""
    lines = text.splitlines()
    scripts = []
    for i, line in enumerate(lines):
        m = re.match(r"^(\s*)(-\s+)?run:\s*(.*)$", line)
        if not m:
            continue
        value = m.group(3).strip()
        if value and value[0] in "|>":
            key_indent = len(m.group(1)) + len(m.group(2) or "")
            body = []
            for follow in lines[i + 1:]:
                if follow.strip() and indent_of(follow) <= key_indent:
                    break
                body.append(follow)
            scripts.append("\n".join(body))
        else:
            scripts.append(value)
    return scripts


def runs_command(scripts, words):
    """True when some step runs `repro <words...>` as a command (after an
    optional `dev-exec` or a `$REPRO`-style variable), outside a comment."""
    pattern = re.compile(
        r"(^|[;&|(]\s*|\s)(dev-exec\s+)?(repro|\"?\$\{?REPRO[A-Z_]*\}?\"?)\s+"
        + r"\s+".join(map(re.escape, words)) + r"(\s|$)")
    for script in scripts:
        for raw in script.splitlines():
            line = raw.split(" #", 1)[0]
            if line.lstrip().startswith("#"):
                continue
            if pattern.search(line):
                return True
    return False


def workflow_failures(text):
    failures = []
    events = triggers(text)
    for event in ("pull_request", "push"):
        branches = events.get(event, "absent")
        if branches == "absent":
            failures.append(f"ci.yml has no `{event}` trigger")
        elif branches is None or MAINLINE not in branches:
            failures.append(
                f"ci.yml's `{event}` trigger does not name `{MAINLINE}` "
                f"(branches: {branches})")
    for event, branches in events.items():
        if branches and "agents" in branches:
            failures.append(
                f"ci.yml's `{event}` trigger names `agents`; no workflow "
                "may trigger on the agents integration branch")
    scripts = run_scripts(text)
    for gate in (["lint"], ["test"]):
        if not runs_command(scripts, gate):
            failures.append(f"ci.yml runs no `repro {' '.join(gate)}` step")
    return failures


def config_siblings(text):
    """Every sibling checkout `config.nims` resolves by default."""
    names = set(re.findall(r'addDependencyPath\("[A-Z_]+",\s*"([^"]+)"\)', text))
    if re.search(r'else:\s*"\.\."\s*/\s*"reprobuild"', text):
        names.add("reprobuild")
    return names


def pinned_block(text):
    """The names in the `pinned:` block of the package in `repro.nim`."""
    lines = text.splitlines()
    start = next((i for i, l in enumerate(lines)
                  if re.match(r"^\s+pinned:\s*(#.*)?$", l)), None)
    if start is None:
        return set()
    names = set()
    for line in meaningful(block(lines, start)):
        m = re.match(r'^\s*"([^"]+)"\s*(#.*)?$', line)
        if not m:
            raise AssertionError(f"unreadable pinned: entry: {line!r}")
        names.add(m.group(1))
    return names


def sibling_entries(text):
    entries = {}
    for raw in text.splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        m = re.match(r"^([A-Za-z0-9_.-]+)\s*(!=|=)?\s*(\S*)$", line)
        if not m:
            raise AssertionError(f"unreadable sibling-repos entry: {raw!r}")
        entries[m.group(1)] = (m.group(2), m.group(3))
    return entries


def locked_deps(text):
    """Names the committed lock pins, other than this repository itself."""
    pinned = {}
    for m in re.finditer(r'\{ name = "([^"]+)",([^}]*)\}', text):
        name, rest = m.group(1), m.group(2)
        rev = re.search(r'revision = "([0-9a-f]*)"', rest)
        if 'self = "true"' in rest or rev is None:
            continue
        pinned[name] = rev.group(1)
    return pinned


class CiWorkflowTests(unittest.TestCase):
    def test_workflow_exists(self):
        self.assertTrue(
            WORKFLOW.is_file(),
            f"{WORKFLOW.relative_to(ROOT)} is missing: pull requests into "
            f"`{MAINLINE}` run no CI")

    def test_workflow_gates_pull_requests_into_the_mainline(self):
        self.assertTrue(WORKFLOW.is_file(), "ci.yml is missing")
        self.assertEqual(
            workflow_failures(WORKFLOW.read_text(encoding="utf-8")), [])

    def test_sibling_list_covers_config_nims(self):
        self.assertTrue(SIBLINGS.is_file(), "no .github/sibling-repos")
        wanted = config_siblings(CONFIG_NIMS.read_text(encoding="utf-8"))
        self.assertIn("reprobuild", wanted)
        listed = sibling_entries(SIBLINGS.read_text(encoding="utf-8"))
        self.assertEqual(sorted(wanted - set(listed)), [],
                         "siblings config.nims reads that CI would not clone")

    def test_pinned_block_names_the_config_nims_siblings(self):
        # repro.lock pins exactly what `pinned:` names, so a sibling missing
        # there is one `clone-siblings` refuses to clone.
        wanted = config_siblings(CONFIG_NIMS.read_text(encoding="utf-8"))
        self.assertEqual(
            sorted(pinned_block(RECIPE.read_text(encoding="utf-8"))),
            sorted(wanted))

    def test_sibling_entries_resolve(self):
        self.assertTrue(SIBLINGS.is_file(), "no .github/sibling-repos")
        pinned = locked_deps(LOCK.read_text(encoding="utf-8"))
        for name, (op, rev) in sibling_entries(
                SIBLINGS.read_text(encoding="utf-8")).items():
            with self.subTest(sibling=name):
                if op is None:
                    self.assertIn(name, pinned,
                                  "a bare entry the committed repro.lock "
                                  "does not pin is refused by clone-siblings")
                    self.assertRegex(pinned[name], FULL_SHA)
                else:
                    self.assertRegex(rev, FULL_SHA)


def self_check():
    """The reader must refuse workflows that do not gate, or it proves nothing."""
    good = """name: CI
on:
  pull_request:
    branches: [dev]
  push:
    branches:
      - dev
jobs:
  lint:
    steps:
      - run: dev-exec repro lint --daemon=off
  test:
    steps:
      - name: test
        run: |
          set -e
          "$REPROBUILD_REPRO" test --daemon=off
"""
    assert workflow_failures(good) == [], workflow_failures(good)
    bad = {
        "agents trigger": good.replace("branches: [dev]", "branches: [dev, agents]"),
        "no pull_request": good.replace("  pull_request:\n    branches: [dev]\n", ""),
        "no lint": good.replace("dev-exec repro lint --daemon=off",
                                "echo skip  # repro lint"),
        "push not on mainline": good.replace("      - dev\n", "      - stable\n"),
    }
    for label, text in bad.items():
        assert workflow_failures(text), f"self-check: {label} was accepted"
    assert config_siblings(
        'addDependencyPath("X_SRC", "nim-x")\n  else: ".." / "reprobuild"\n'
    ) == {"nim-x", "reprobuild"}
    assert pinned_block(
        'package p:\n  pinned:\n    "a"\n    # c\n    "b"\n\n  devEnv:\n'
    ) == {"a", "b"}


if __name__ == "__main__":
    self_check()
    result = unittest.main(exit=False, verbosity=2).result
    sys.exit(0 if result.wasSuccessful() else 1)

## The npm closure-manifest generator's walk over a lock file, for the
## closures of a from-source build (`--project-build`): a link from the
## project to itself is the tree being built, `--with-dev` adds what the
## project's development dependencies need, and a libc in `--platform` keeps
## only the matching member of a glibc/musl pair.
##
## Mock, justified: the lock below is written for the test. It has the shape
## npm 11 records for these cases (ESLint's `"eslint": "file:."` and its
## development workspace link; a build tool's optional per-platform
## bindings), and the walk reads nothing but the lock, so a recorded
## registry lock would only make the expected keys harder to see. Downloading
## and verifying the archives is not exercised: it needs the network.

import std/[algorithm, json, sequtils, unittest]

import ../tools/npm_closure_manifest as generator

const Registry = "https://registry.npmjs.org/"

proc member(name: string; extra: JsonNode = newJObject()): JsonNode =
  result = %*{
    "version": "1.0.0",
    "resolved": Registry & name & "/-/" & name & "-1.0.0.tgz",
    "integrity": "sha512-unused"}
  for key, value in extra.pairs:
    result[key] = value

proc demoLock(workspace = false): JsonNode =
  ## `demo` depends on `lib`, which requires `demo` back as a peer;
  ## `demo` depends on itself for development (`file:.`), on `tool`, whose
  ## native binding comes per platform, and, with `workspace`, on a
  ## development workspace of its own repository.
  result = %*{
    "": {
      "name": "demo", "version": "1.0.0",
      "dependencies": {"lib": "^1.0.0"},
      "devDependencies": {"demo": "file:.", "tool": "^1.0.0"}},
    "node_modules/demo": {"resolved": "", "link": true},
    "node_modules/lib": member("lib", %*{"peerDependencies": {"demo": "*"}}),
    "node_modules/tool": member("tool", %*{
      "dev": true,
      "optionalDependencies": {"tool-linux-x64-gnu": "1.0.0",
                               "tool-linux-x64-musl": "1.0.0",
                               "tool-darwin-arm64": "1.0.0"}}),
    "node_modules/tool-linux-x64-gnu": member("tool-linux-x64-gnu", %*{
      "dev": true, "optional": true,
      "os": ["linux"], "cpu": ["x64"], "libc": ["glibc"]}),
    "node_modules/tool-linux-x64-musl": member("tool-linux-x64-musl", %*{
      "dev": true, "optional": true,
      "os": ["linux"], "cpu": ["x64"], "libc": ["musl"]}),
    "node_modules/tool-darwin-arm64": member("tool-darwin-arm64", %*{
      "dev": true, "optional": true, "os": ["darwin"], "cpu": ["arm64"]})}
  if workspace:
    result[""]["devDependencies"]["ws"] = %"file:packages/ws"
    result["node_modules/ws"] = %*{"resolved": "packages/ws", "link": true}
    result["packages/ws"] = %*{"dev": true}

proc keys(entries: seq[ClosureEntry]): seq[string] =
  entries.mapIt(it.key).sorted()

suite "npm closure manifest generator, project builds":
  test "a link to the project itself is the build tree, not a member":
    # `lib`'s peer reaches `node_modules/demo`, the link back to the
    # project; the development workspace is never reached.
    check keys(walkClosure(demoLock(workspace = true), "", "",
      projectBuild = true)) == @["node_modules/lib"]

  test "--with-dev adds the development closure for the platform":
    check keys(walkClosure(demoLock(), "", "linux-x64", projectBuild = true,
      withDev = true)) == @["node_modules/lib", "node_modules/tool",
        "node_modules/tool-linux-x64-gnu", "node_modules/tool-linux-x64-musl"]

  test "a libc in the platform keeps only the matching binding":
    check keys(walkClosure(demoLock(), "", "linux-x64-glibc",
      projectBuild = true, withDev = true)) == @["node_modules/lib",
        "node_modules/tool", "node_modules/tool-linux-x64-gnu"]
    check keys(walkClosure(demoLock(), "", "linux-x64-musl",
      projectBuild = true, withDev = true)) == @["node_modules/lib",
        "node_modules/tool", "node_modules/tool-linux-x64-musl"]

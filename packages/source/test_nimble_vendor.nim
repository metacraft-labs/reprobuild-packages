## The pinned-closure helper the Nim application recipes share: its
## manifest format refuses what it cannot verify, and its fetch and compile
## programs say what they do.

import std/[strutils, unittest]

import ./nimble_vendor

const
  Header = NimbleVendorManifestHeader & "\n"
  Commit = "0123456789abcdef0123456789abcdef01234567"
  Sha = "89abcdef0123456789abcdef0123456789abcdef0123456789abcdef01234567"

proc line(name, url, version, commit, sha, srcDir: string): string =
  [name, url, version, commit, sha, srcDir].join("\t") & "\n"

suite "nimble vendor manifest":
  test "parses the six fields of each line, in file order":
    let closure = parseNimbleVendorManifest(Header &
      "# name\tgit-url\tversion\tcommit\tsha256\tsrcDir\n" &
      line("regex", "https://github.com/nitely/nim-regex", "v0.26.3",
        Commit, Sha, "src") &
      line("unicodedb", "https://github.com/nitely/nim-unicodedb", "0.13.2",
        Commit, Sha, "src") &
      line("jsony", "https://github.com/treeform/jsony", "#" & Commit,
        Commit, Sha, "."))
    check closure.len == 3
    check closure[0].name == "regex"
    check closure[0].srcDir == "src"
    check closure[2].version == "#" & Commit
    check nimbleSearchPath("/p", closure[0]) ==
      "/p/" & NimbleSourcesSubdir & "/regex/src"
    check nimbleSearchPath("/p", closure[2]) ==
      "/p/" & NimbleSourcesSubdir & "/jsony"

  test "refuses what it could not verify or place":
    expect ValueError:
      discard parseNimbleVendorManifest(
        line("x", "https://e.org/x", "1", Commit, Sha, "."))
    expect ValueError:
      discard parseNimbleVendorManifest(Header &
        line("x", "https://e.org/x", "1", Commit[0 .. 38], Sha, "."))
    expect ValueError:
      discard parseNimbleVendorManifest(Header &
        line("x", "https://e.org/x", "1", Commit, Sha.toUpperAscii, "."))
    expect ValueError:
      discard parseNimbleVendorManifest(Header &
        line("x", "http://e.org/x", "1", Commit, Sha, "."))
    expect ValueError:
      discard parseNimbleVendorManifest(Header &
        line("x", "https://e.org/x", "1", Commit, Sha, "../up"))
    expect ValueError:
      discard parseNimbleVendorManifest(Header &
        line("x", "https://e.org/x", "1", Commit, Sha, ".") &
        line("x", "https://e.org/y", "1", Commit, Sha, "."))
    expect ValueError:
      discard parseNimbleVendorManifest(Header & "x\thttps://e.org/x\n")

suite "nimble source fetch":
  test "fetches the commit, verifies the archive, then unpacks it":
    let s = NimbleSource(name: "regex",
      url: "https://github.com/nitely/nim-regex", version: "v0.26.3",
      commit: Commit, sha256: Sha, srcDir: "src")
    let script = nimbleSourceFetchScript("/p", s)
    let fetchAt = script.find("fetch -q --depth 1 origin \"" & Commit & "\"")
    let verifyAt = script.find("echo \"" & Sha & "  /p/" &
      NimbleFetchScratchSubdir & "/" & Sha & ".tar\" | sha256sum -c -")
    let unpackAt = script.find("tar -xf \"/p/" & NimbleFetchScratchSubdir &
      "/" & Sha & ".tar\"")
    check fetchAt >= 0
    check verifyAt > fetchAt
    check unpackAt > verifyAt
    check "git archive --format=tar HEAD" in script
    check "--strip-components=0" in script
    check ("mv \"/p/" & NimbleSourcesSubdir & "/regex.repro-extract-" & Sha &
      "\" \"/p/" & NimbleSourcesSubdir & "/regex\"") in script
    check nimbleSourceFetchId("mooSource", s) == "nimble-fetch-mooSource-regex"
    check nimbleSourceStamp("/p", s) ==
      "/p/" & NimbleFetchScratchSubdir & "/" & Sha & ".stamp"
    for tool in ["git", "sha256sum", "tar"]:
      check tool in NimbleFetchTools

suite "nim application compile":
  test "compiles with only the vendored closure on the search path":
    let script = nimAppCompileScript("/b", "/b/nimcache", "/s/src/app.nim",
      @["/v/regex/src"], @["-d:release", "--passL:-L/l/usr/lib"],
      @[("app", "app")])
    for word in ["'--noNimblePath'", "'--skipUserCfg'", "'--skipParentCfg'",
                 "'--path:/v/regex/src'", "'-d:release'",
                 "'--passL:-L/l/usr/lib'", "'--nimcache:/b/nimcache'",
                 "'--out:/b/app'", "'/s/src/app.nim'"]:
      check word in script
    check "cp '/b/app' '/b/destdir/usr/bin/app'" in script

  test "exports the compile environment before the compile":
    let script = nimAppCompileScript("/b", "/b/nimcache", "/s/app.nim", @[],
      @[], @[("app", "app")], env = @[("GIT_DIR", "/dev/null")])
    let exportAt = script.find("export GIT_DIR='/dev/null'; ")
    check exportAt >= 0
    check exportAt < script.find("'nim' 'c'")

  test "a patch runs in a copy of the tree, which is then compiled":
    let app = NimApplication(packageName: "mooSource", name: "moo",
      source: NimbleSource(name: "moo", url: "https://example.org/moo",
        version: "v1.0.0", commit: '1'.repeat(40), sha256: 'a'.repeat(64),
        srcDir: "."),
      mainModule: "moo.nim", binaries: @[("moo", "moo")],
      patchScript: "rm -f vendored.a", patchTools: @["find"])
    let script = nimApplicationScript("/r", "/r/b", app, @[], @[])
    let copyAt = script.find("cp -a '/r/" & NimbleSourcesSubdir &
      "/moo/.' '/r/b/tree/'; ")
    let patchAt = script.find("(cd '/r/b/tree' && rm -f vendored.a); ")
    check copyAt >= 0
    check patchAt > copyAt
    check script.find("'nim' 'c'") > patchAt
    check "'/r/b/tree/moo.nim'" in script
    var unpatched = app
    unpatched.patchScript = ""
    let direct = nimApplicationScript("/r", "/r/b", unpatched, @[], @[])
    check "/r/b/tree" notin direct
    check "'/r/" & NimbleSourcesSubdir & "/moo/moo.nim'" in direct

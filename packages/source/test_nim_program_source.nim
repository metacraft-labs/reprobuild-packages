## The shared build program of the Nim-program recipes: the tree is
## assembled in order, submodule trees replace their empty directories, and
## the compile skips this catalog's configuration.

import std/[strutils, unittest]

import repro_dsl_stdlib/operations/pinned_fetch

import ./nim_program_source

const Sample = NimProgram(
  package: "sampleSource",
  sourcesId: "sample",
  archives: @[
    NimSourceArchive(archive: githubCommitArchive("app", "o/app",
      "1111111111111111111111111111111111111111", repeat('a', 64))),
    NimSourceArchive(archive: githubCommitArchive("lib", "o/lib",
      "2222222222222222222222222222222222222222", repeat('b', 64)),
      dest: "deps/lib", searchPath: "deps/lib/src"),
    NimSourceArchive(archive: githubCommitArchive("c", "o/c",
      "3333333333333333333333333333333333333333", repeat('c', 64)),
      dest: "deps/lib/c/csources"),
  ],
  entries: @[NimEntryPoint(source: "src/app.nim", binary: "app")],
  flags: @["-d:x"],
  prepare: @["true"])

suite "nim program source":
  test "a GitHub commit archive strips its one leading directory":
    let a = githubCommitArchive("n", "owner/repo",
      "4444444444444444444444444444444444444444", repeat('d', 64))
    check a.url == "https://github.com/owner/repo/archive/" &
      "4444444444444444444444444444444444444444.tar.gz"
    check a.stripComponents == 1
    check a.kind == pakTarball

  test "the tree is assembled in archive order before the compile":
    let script = nimProgramBuildScript(Sample, "/b", "/s")
    let app = script.find("cp -a '/s/app'/. '/b/tree'/;")
    let lib = script.find("cp -a '/s/lib' '/b/tree/deps/lib';")
    let c = script.find("rm -rf '/b/tree/deps/lib/c/csources';")
    let prepare = script.find("(cd '/b/tree' && true);")
    let compile = script.find("'nim' 'c'")
    check app >= 0
    check app < lib and lib < c and c < prepare and prepare < compile

  test "the compile skips parent and user configuration":
    let args = nimProgramCompileArgs(Sample, "/t", "/n",
      Sample.entries[0], "/o/app")
    check args[0 .. 1] == @["nim", "c"]
    for flag in NimProgramCommonFlags:
      check flag in args
    check "--path:/t/deps/lib/src" in args
    check "--path:/t/deps/lib/c/csources" notin args
    check "--typeHashPathMap:/t/=/sample/" notin args
    check args[^2 .. ^1] == @["--out:/o/app", "src/app.nim"]
    check args.find("-d:x") < args.find("--out:/o/app")

  test "a fork-compiled program maps its tree in type hashes":
    var forked = Sample
    forked.forkCompiler = true
    let args = nimProgramCompileArgs(forked, "/t", "/n",
      forked.entries[0], "/o/app")
    check "--typeHashPathMap:/t/=/sample/" in args

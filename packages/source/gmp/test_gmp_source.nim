## Recipe test for GNU MP: the pinned release, and the configure fix that
## lets GMP 6.3.0 configure under GCC 15's default C23 mode.

import std/[os, osproc, strutils, unittest]
when defined(reproProviderMode):
  import repro_core

import repro_project_dsl
import ./repro

# The lines GMP 6.3.0's shipped configure uses in "long long reliability
# test 1", copied verbatim. The script carries the test twice.
const ReliabilityTest = """
typedef unsigned long long t1;typedef t1*t2;
void g(){}
void h(){}
static __inline__ t1 e(t2 rp,t2 up,int n,t1 v0)
{t1 c,x,r;int i;if(v0){c=1;for(i=1;i<n;i++){x=up[i];r=x+1;rp[i]=r;}}return c;}
void f(){static const struct{t1 n;t1 src[9];t1 want[9];}d[]={{1,{0},{1}},};t1 got[9];int i;
for(i=0;i<1;i++){if(e(got,got,9,d[i].n)==0)h();g(i,d[i].src,d[i].n,got,d[i].want,9);if(d[i].n)h();}}
"""

proc applyPatch(configure: string): tuple[output: string, exitCode: int,
    configure: string] =
  ## Runs the recipe's patch command the way the configure action does: from
  ## the recipe root, after `set -e`, against `./src/configure`.
  let root = getTempDir() / "gmp-c23-patch-" & $getCurrentProcessId()
  removeDir(root)
  createDir(root / "src")
  defer: removeDir(root)
  writeFile(root / "src" / "configure", configure)
  let (output, exitCode) = execCmdEx("sh -c " &
    quoteShell("set -e; " & GmpC23ConfigurePatch & "; echo patched"),
    workingDir = root)
  (output, exitCode, readFile(root / "src" / "configure"))

suite "gmp source recipe":
  test "pins the GNU release tarball":
    let spec = registeredFetchSpec("gmpSource")
    check spec.url == "https://ftp.gnu.org/gnu/gmp/gmp-6.3.0.tar.bz2"
    check spec.hashHex ==
      "ac28211a7cfb609bae2e2c8d6058d66c8fe96434f740cf6fe2e47b000d1c20cb"
    check spec.extractStrip == 1

  test "declares the tools the configure fix runs":
    let deps = registeredAuthoredNativeBuildDeps("gmpSource")
    check "sed" in deps
    check "grep" in deps

  test "gives the reliability test full prototypes":
    let res = applyPatch(ReliabilityTest & ReliabilityTest)
    check res.exitCode == 0
    check "patched" in res.output
    check res.configure.count(
      "void g(int a,t1 const*b,t1 c,t2 d,t1 const*e,int f){}\n") == 2
    check res.configure.count("void h(void){}\n") == 2
    check res.configure.count("void f(void){static const struct") == 2
    check "(){" notin res.configure

  test "applying it twice leaves the script unchanged":
    let once = applyPatch(ReliabilityTest & ReliabilityTest)
    let twice = applyPatch(once.configure)
    check twice.exitCode == 0
    check twice.configure == once.configure

  test "fails when the configure script no longer has the test":
    # A version bump that moved or fixed the test must stop the build rather
    # than configure with an untested assumption.
    let res = applyPatch("#! /bin/sh\necho no reliability test here\n")
    check res.exitCode != 0
    check "patched" notin res.output
    check "no longer applies" in res.output

  test "fails when only one copy of the test is rewritten":
    let res = applyPatch(ReliabilityTest)
    check res.exitCode != 0
    check "patched" notin res.output

  test "fails when a declaration the fix does not rewrite is left":
    # The final guard: any `void g(){`, `h(){` or `f(){` that survives the
    # rewrite (here a third copy of `h` in another layout) stops the build.
    let res = applyPatch(ReliabilityTest & ReliabilityTest & "void h(){ }\n")
    check res.exitCode != 0
    check "patched" notin res.output
    check "no longer applies" in res.output

  when defined(reproProviderMode):
    test "the configure action applies the fix before configure runs":
      let projectRoot = currentSourcePath.parentDir
      let request = ProviderGraphRequest(kind: prkGraphInvocation,
        providerArtifactId: "test-provider", entryPointId: "gmpSource.root",
        entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
        arguments: projectRoot, namespace: "project")
      let fragment = buildPackageFragment(PackageDef(packageName: "gmpSource",
        sourceFile: projectRoot / "repro.nim"), request,
        proc() = buildGmpSourcePackage(), includeDefault = false)
      var found = 0
      for node in fragment.nodes:
        if node.kind != gnkAction: continue
        let action = decodeBuildActionPayload(toBytes(node.payload))
        if action.commandStatsId != "autotools_package.configure": continue
        for arg in action.call.arguments:
          if arg.name == "argv":
            let script = arg.encodedValue
            let at = script.find(GmpC23ConfigurePatch)
            check at >= 0
            check at < script.find("configure --")
            inc found
      check found == 1

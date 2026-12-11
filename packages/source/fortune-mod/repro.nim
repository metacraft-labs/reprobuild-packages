## fortune-mod built from the upstream 3.26.1 release.
##
## fortune-mod is the maintained fork of BSD `fortune`: `fortune` prints a
## random quotation, `strfile` indexes a quotation file into the `.dat`
## table `fortune` reads, and `unstr` turns a table back into text. The
## release also installs `rot`, the ROT13 filter the offensive set uses, and
## (with the default configuration) 44 quotation databases.
##
## ## Source and digest
##
## Upstream publishes the 3.26.1 tarball only on its project site, not as a
## GitHub release asset (GitHub's newest asset is 3.26.0), and publishes no
## checksum or signature. The SHA-256 below is of bytes downloaded from the
## project site for this recipe; no distribution packages 3.26.1 yet, so
## there was no second record to compare with. 3.26.1 is the first tarball
## that ships its generated man pages, which is why this recipe needs no
## DocBook toolchain.
##
## Built in the cloud sandbox (V2): `repro build` in path mode against the
## catalog's `recode` and `rinutils` built from source. Run without
## arguments, the installed `fortune` reads the databases from
## `/usr/share/games/fortunes`.
##
## Upstream defect in 3.26.1, patched here: `unstr` reads a table's header
## without converting it from network byte order, so on a little-endian
## host it calls every sorted or randomized table "in file order" and stops
## (with `-c` it writes the strings, then exits 1 past the last offset).
## `FortuneModUnstrByteOrderPatch` converts the five header fields after
## reading them. Upstream's master branch still has the defect.
##
## ## Build
##
## A CMake project; Perl drives the man-page template and the copying of the
## quotation files, and the freshly built `strfile` indexes them.
##
## * `recode` is a build and run-time dependency: CMake links `fortune`
##   against `librecode` when `recode.h` is on the include path.
## * `rinutils` is a build dependency. The tarball bundles rinutils 0.10.2;
##   `find_package(Rinutils)` prefers the catalog's 0.10.3 when it is on
##   the CMake prefix path.
## * `fortune` is installed to `bin` instead of `games`, as Nixpkgs'
##   `not-a-game.patch` does.
## * The rules that regenerate the DocBook sources, the shipped man pages
##   and `datfiles/rules-of-acquisition` inside the source tree are dropped.
##   Their outputs ship in the tarball, and on a fresh build tree Ninja would
##   rerun them (it has no log entry for the shipped files), which needs
##   App::XML::DocBook::Builder, xsltproc and the DocBook stylesheets. Nixpkgs
##   provides that toolchain instead, because it builds 3.26.0, which does
##   not ship the generated pages.
##
## The quotation directories are compiled into `fortune`. Upstream derives
## them from the CMake install prefix, which here is the build's staging
## tree, so the recipe sets them to where they are installed:
## `COOKIEDIR=/usr/share/games/fortunes` (with `off/` inside it) for the
## databases this package ships, and upstream's
## `LOCALDIR=/usr/local/share/games/fortunes` (with its `off/`) for a site's
## own. The two rules that install the databases use those variables as
## their destination, so they are patched to the same paths relative to the
## prefix, which `cmake --install --prefix` places in the staging tree.
## Nixpkgs instead keeps the prefix-derived directories (its prefix is the
## final store path) and sets `LOCALDIR=$out/share/fortunes`.
##
## The test suite needs valgrind and several CPAN modules and is not part of
## the default build; it is not run, as in Nixpkgs.
##
## ## Options
##
## `offensive` mirrors Nixpkgs' `withOffensive`, with the same default
## (`false`). Off, it passes `NO_OFFENSIVE` (no `off/` databases, and
## `fortune -o` reports there are none) and drops the `men-women` database,
## which Nixpkgs removes in the same configuration. Spack does not package
## fortune-mod.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FortuneModVersion* = "3.26.1"
  FortuneModTag* = "fortune-mod-" & FortuneModVersion
  FortuneModRepository* = "https://github.com/shlomif/fortune-mod"
  FortuneModSourceUrl* =
    "https://www.shlomifish.org/open-source/projects/fortune-mod/arcs/" &
      "fortune-mod-" & FortuneModVersion & ".tar.xz"
  FortuneModSourceSha256* =
    "a1e94be9b5a449d6192ae6c9b273ebbec09b8d9d48ce9984839230e115b20cc1"
  FortuneModBuildDir* = ".repro/build/fortune-mod"
  FortuneModOffensiveConfigKey* = "package.fortuneModSource.offensive"
  FortuneModNativeBuildDeps* = [
    "cmake >=3.10",
    "ninja",
    "gcc >=11",
    "perl",
    "sed",
    "grep",
  ]
  FortuneModBuildDeps* = ["recode", "rinutils"]
  FortuneModRuntimeDeps* = ["recode"]
  ## Install `fortune` to `bin` rather than `games`.
  FortuneModBinDirPatch* =
    "sed -i 's|^    \"games\"$|    \"bin\"|' src/CMakeLists.txt"
  ## Drop the rules that rewrite the shipped DocBook sources and man pages,
  ## keeping the directory `INSTALL_RENAME_MAN` reads `strfile.man` from.
  FortuneModManPagePatch* =
    "sed -i -e '/^_fortune__generate_docbook(/d'" &
      " -e '/^_fortune__generate_manpage(\"randstr\")$/d'" &
      " -e 's|^_fortune__generate_manpage(\"strfile\")$|" &
      "SET (_my_man_page_dir \"${CMAKE_CURRENT_SOURCE_DIR}/util\")|'" &
      " src/CMakeLists.txt"
  ## Drop the rule that rewrites the shipped `rules-of-acquisition`.
  FortuneModRulesOfAcquisitionPatch* =
    "sed -i '/^ADD_CUSTOM_COMMAND($/,/^)$/d' src/datfiles/CMakeLists.txt"
  ## Drop the `men-women` database when the offensive set is off.
  FortuneModMenWomenPatch* = "sed -i '/^    men-women$/d' src/CMakeLists.txt"
  ## Where the installed `fortune` reads quotations: the databases this
  ## package installs, and a site's own under `/usr/local`.
  FortuneModCookieDir* = "/usr/share/games/fortunes"
  FortuneModLocalDir* = "/usr/local/share/games/fortunes"
  FortuneModDirectoryCacheVars* = [
    "COOKIEDIR=" & FortuneModCookieDir,
    "OCOOKIEDIR=" & FortuneModCookieDir & "/off",
    "LOCALDIR=" & FortuneModLocalDir,
    "LOCALODIR=" & FortuneModLocalDir & "/off",
  ]
  ## Install the databases under the install prefix, not at the absolute
  ## directories compiled into `fortune`. The `grep` fails the build if the
  ## rule stops matching, rather than letting it install outside the
  ## staging tree.
  FortuneModCookieInstallPatch* =
    "sed -i 's|^    DESTINATION \"${COOKIEDIR}\"$|" &
      "    DESTINATION \"share/games/fortunes\"|' " &
      "src/datfiles/CMakeLists.txt; " &
      "grep -q '^    DESTINATION \"share/games/fortunes\"$' " &
      "src/datfiles/CMakeLists.txt"
  FortuneModOffensiveInstallPatch* =
    "sed -i 's|^    DESTINATION \"${OCOOKIEDIR}\"$|" &
      "    DESTINATION \"share/games/fortunes/off\"|' " &
      "src/datfiles/off/CMakeLists.txt; " &
      "grep -q '^    DESTINATION \"share/games/fortunes/off\"$' " &
      "src/datfiles/off/CMakeLists.txt"
  ## Convert `unstr`'s table header from network byte order right after
  ## reading it (once: the `grep` keeps a rerun from converting twice).
  FortuneModUnstrHeaderConversion* =
    "    tbl.str_version = ntohl(tbl.str_version);" &
      " tbl.str_numstr = ntohl(tbl.str_numstr);" &
      " tbl.str_longlen = ntohl(tbl.str_longlen);" &
      " tbl.str_shortlen = ntohl(tbl.str_shortlen);" &
      " tbl.str_flags = ntohl(tbl.str_flags);"
  FortuneModUnstrByteOrderPatch* =
    "grep -q 'tbl.str_flags = ntohl(tbl.str_flags);' src/util/unstr.c || " &
      "sed -i '/^    err_fread(tbl.stuff, sizeof(tbl.stuff), 1, Dataf);$/a\\" &
      FortuneModUnstrHeaderConversion & "' src/util/unstr.c; " &
      "grep -q 'tbl.str_flags = ntohl(tbl.str_flags);' src/util/unstr.c"

proc offensiveRequested*(): bool =
  ## Whether this build includes the offensive databases: the `offensive`
  ## configurable, `false` unless overridden.
  readConfigurable[bool](FortuneModOffensiveConfigKey)

proc fortuneModSourcePatches*(offensive: bool): seq[string] =
  result = @[
    FortuneModBinDirPatch,
    FortuneModManPagePatch,
    FortuneModRulesOfAcquisitionPatch,
    FortuneModCookieInstallPatch,
    FortuneModOffensiveInstallPatch,
    FortuneModUnstrByteOrderPatch,
  ]
  if not offensive:
    result.add(FortuneModMenWomenPatch)

proc fortuneModCmakeOptions*(offensive: bool): seq[string] =
  result = @FortuneModDirectoryCacheVars
  if not offensive:
    result.add("NO_OFFENSIVE=ON")

package fortuneModSource:
  versions:
    "3.26.1":
      sourceRevision = FortuneModTag
      sourceUrl = FortuneModSourceUrl
      sourceRepository = FortuneModRepository

  fetch:
    url: FortuneModSourceUrl
    sha256: FortuneModSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.10"
    "ninja"
    "gcc >=11"
    ## Generates `fortune.6` and copies the quotation files.
    "perl"
    ## Applies the source adjustments listed above.
    "sed"
    ## Checks that each adjustment still matches upstream's sources.
    "grep"

  buildDeps:
    ## `librecode`, linked into `fortune` when `recode.h` is found.
    "recode"
    ## The helper headers (`rinutils/count.h`, `rinutils/unused.h`).
    "rinutils"

  config:
    ## Build and install the offensive databases (`fortune -o`). Mirrors
    ## Nixpkgs' `withOffensive`; off by default, as there.
    offensive: bool = false

  executable fortune:
    discard

  executable strfile:
    discard

  executable unstr:
    discard

  build:
    setCurrentOwningPackageOverride("fortuneModSource")
    try:
      let offensive = offensiveRequested()
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = FortuneModBuildDir,
        generator = "Ninja",
        cacheVars = fortuneModCmakeOptions(offensive),
        srcPatches = fortuneModSourcePatches(offensive))
      discard pkg.executable("fortune")
      discard pkg.executable("strfile")
      discard pkg.executable("unstr")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `fortune` loads `librecode` at run time.
    "recode"

## Source-from-tarball glibc recipe — the FORTY-SECOND real from-source
## production recipe to exercise the M9.H/I/K trio. glibc is the
## CANONICAL C library + dynamic linker every glibc-flavoured Linux
## userland binary links against. This is the **full glibc from
## source**, complementing the existing R5/R6 bootstrap glibc-2.42
## wrappers in ``recipes/bootstrap/tcc-chain/`` (which lift only the
## minimal subset needed to bootstrap a working compiler from hex0).
## The from-source recipe here builds the full library family
## (libc + libm + libpthread + libdl + librt + libcrypt + ld-linux) +
## ships the dynamic linker as an executable artifact.
##
## ## Why glibc matters for the v1 desktop story
##
## glibc is the foundation of every glibc-flavoured Linux userland.
## Every binary in /usr/bin links against libc.so.6, every floating-
## point-heavy binary links against libm.so.6, every threaded binary
## links against libpthread.so.0 (recently merged into libc.so.6 since
## glibc 2.34 but the SONAME stays for back-compat), every plugin-
## loading binary links against libdl.so.2, every clock-using binary
## links against librt.so.1, and every password-handling binary links
## against libcrypt.so.1. The dynamic linker (``ld-linux-x86-64.so.2``)
## is what the kernel hands every dynamically-linked ELF to at exec
## time. The musl-flavoured Linux userland is OUT OF SCOPE for v1 — the
## reproos-mvp target is a glibc Debian/Ubuntu-equivalent userland.
##
## ## Relationship to the R5/R6 bootstrap glibc
##
## The bootstrap glibc-2.42 wrappers under
## ``recipes/bootstrap/tcc-chain/`` lift only the minimal C library
## surface needed to bootstrap a working compiler from hex0 → tcc →
## gcc. They DO NOT ship libm / libpthread / libdl / librt / libcrypt
## and they DO NOT register the dynamic linker as a typed artifact.
## This recipe is the complement: the FULL glibc build that closes
## the foundation tier for the desktop story. The two coexist in the
## package universe — the bootstrap recipes are consumed by the lift
## chain only; everything downstream of the lifted gcc consumes the
## full glibc registered HERE.
##
## ## sha256 strategy
##
## The upstream 2.42 .tar.xz is fetched from ftp.gnu.org and pinned by its
## sha256. Once fetched, reprobuild's content-addressed source cache makes
## subsequent builds independent of the network.
##
## ## Version choice — 2.42
##
## glibc releases are cut on sourceware.org under tags of the form
## ``glibc-<X>.<Y>``. 2.42 matches the repository development toolchain and
## bootstrap wrappers while remaining backward-compatible with packages built
## against glibc 2.40. The 2.34 cut folded libpthread, libdl, and librt into
## libc.so.6 while preserving their compatibility SONAMEs.
##
## sha256 = d1775e32e4628e64ef930f435b67bb63af7599acb6be2b335b9f19f16509f17f
##  (computed locally over the upstream ``glibc-2.42.tar.xz`` release).
##
## ## Upstream fixes carried on top of 2.42 (SEC-830)
##
## All are commits from sourceware glibc's release/2.42/master branch,
## vendored under ``patches/`` and applied in this order:
##
##   * ``glibc-2.42-language-path.patch`` -- GLIBC-SA-2026-0025
##     (CVE-2026-84243, glibc bug 17142): validates LANGUAGE entries so
##     locale lookups stay within the locale directories. Commit
##     f4fa8bf4cd845d837a44e11cbc1f301b3c390735 (cherry-pick of master
##     03067f3c5e39aec5ec250a44bc1b395a1afd45e8); its NEWS hunk is left out
##     because the 2.42 release tarball has no 2.42.1 section for it.
##   * ``glibc-2.42-output-charset-secure.patch`` -- GLIBC-SA-2026-0033
##     (CVE-2026-136270): AT_SECURE programs ignore OUTPUT_CHARSET.
##     Commit 52413b8eddd0e14bd558a4e20a50639867972717 (cherry-pick of
##     master 360590d3b2339f1418e82806c334a3dffc7313e7) and its test,
##     commit 8b25d5a7c2940f0058a5274006f9ca337824e455.
##   * ``glibc-2.42-strfmon-justification.patch`` -- GLIBC-SA-2026-0017
##     (CVE-2026-19499, glibc bug 34510): right-justification in strfmon.
##     Commit 6ad255db1dad9f2761935d3125b5bc7fa0e6128f (cherry-pick of
##     master b090cf226ff65b913e41536f1f573f500855615c), with its test
##     stdlib/tst-strfmon-bug34510.c, which its Makefile hunk registers.
##   * ``glibc-2.42-cp1255-mb-cur-max.patch`` -- GLIBC-SA-2026-0036
##     (CVE-2026-146838, glibc bug 35092): the CP1255 and CP1258 charmaps
##     declare their MB_CUR_MAX. Commit
##     9e2dfdbdc76198af6aeb8d50ecb264f869694181 (cherry-pick of master
##     622b721b2376ca512bcc4e671c26f1de9555d9a8); upstream adds no test,
##     and its NEWS hunk is left out (release-branch context).
##   * ``glibc-2.42-iso-2022-cn-ext-so.patch`` -- GLIBC-SA-2026-0030
##     (CVE-2026-121758, glibc bug 34774): ISO-2022-CN-EXT handling of an
##     SO byte without a designation. Commit
##     85a0a0562a51c7778918f77ae4bf82e3459eefc0 (cherry-pick of master
##     170ee485fa89b95c3bb7d5606c9812c6c100c9be), with the cases it adds to
##     the already registered iconvdata/tst-iconv-iso-2022-cn-ext.c; its
##     NEWS hunk is left out (release-branch context).
##   * ``glibc-2.42-memalign-alignment.patch`` -- GLIBC-SA-2026-0001
##     (CVE-2026-0861, glibc bug 33796): memalign's alignment check.
##     Commit b0ec8fb689df862171f0f78994a3bdeb51313545 (cherry-pick of
##     master c9188d333717d3ceb7e3020011651f424f749f93), with its update
##     to the registered malloc/tst-malloc-too-large.c.
##   * ``glibc-2.42-scanf-mc-allocation.patch`` -- GLIBC-SA-2026-0009
##     (CVE-2026-5450, glibc bug 34008): scanf %mc buffer allocation.
##     Commit 4ebd33dd77eabe8d4c45232bed4b42a31d2f9edc (cherry-pick of
##     master 839898777226a3ed88c0859f25ffe712519b4ead), with its test
##     stdio-common/tst-vfscanf-bz34008.c, which its Makefile hunk
##     registers.
##   * ``glibc-2.42-tdelete-stack.patch`` -- GLIBC-SA-2026-0018
##     (CVE-2026-19542, glibc bug 34506): tdelete array sizing. Commit
##     2ea357280d82dab462851419a2338d940516a37e (cherry-pick of master
##     e2789c46e3bfdcd67a82bea9946b315c179e83d3); upstream adds no test.
##   * ``glibc-2.42-fopen-ccs-empty.patch`` -- GLIBC-SA-2026-0015
##     (CVE-2026-18374, glibc bug 34574): fopen rejects an empty ccs=
##     value. Commit 2ba6f4c063e9b2d451e25e758d704f33b5d958a6 (cherry-pick
##     of master 9765a538ebf8661a6e5578e01e35a3dd30db7eb4) and its test,
##     commit 552849c43c8f14b35af3c0496502748b9c549a2a (libio/
##     tst-fopen-ccs-empty.c, registered by its Makefile hunk).
##   * ``glibc-2.42-wscanf-terminator.patch`` -- GLIBC-SA-2026-0027
##     (CVE-2026-115819, glibc bug 34989): the terminator of wide scanf %s
##     and %[. Commit f30ac9a9b85be387052f2eb3899fcda52f9f77a1 (cherry-pick
##     of master 3ccbe46830772e17c460a1d28a884a7c59b03d35), with its test
##     stdio-common/tst-wscanf-nul.c, which its Makefile hunk registers;
##     its NEWS hunk is left out (release-branch context).
##   * ``glibc-2.42-origin-secure.patch`` -- GLIBC-SA-2026-0022
##     (CVE-2026-86805, glibc bug 34360) and GLIBC-SA-2026-0023
##     (CVE-2026-95818), whose advisory names the same fix commit:
##     AT_SECURE programs open the
##     normalized $ORIGIN rpath. Commit
##     58927d6ca643e6c5b00625d7b5b323f7e14dc791 (cherry-pick of master
##     ed0c137b97eb940b4b64981e84ed806d3276edd9), with its tests
##     elf/tst-origin-secure and elf/tst-dl-path-normalize, which its
##     Makefile hunk registers.
##   * ``glibc-2.42-ns-sprintrrf-unknown.patch`` -- GLIBC-SA-2026-0011
##     (CVE-2026-5435): ns_sprintrrf formats CERT, TKEY, TSIG and OPT
##     records as unknown. Commit 299e1d25c32c5f9ef78ddd6cbfd0c6a09a1f4227
##     (cherry-pick of master ca44a6609c29a683b03575fa035c6d17aa591e72),
##     preceded by the four earlier release-branch commits it needs to
##     apply and build, all carried byte for byte in branch order:
##     f2f55eac9e6f1167486f2694dea88adf87c77fdd "resolv: Declare
##     __p_class_syms, __p_type_syms for internal use",
##     3c27e5170c456a69807348de8586c123f62a51f6 "resolv: Fix ns_sprintrrf
##     formatting of class, type values (bug 34289)",
##     509d819cea20f5d6c615eed1f869cc930effd9d2 "resolv: Improve formatting
##     of unknown records in ns_sprintrrf" and
##     05dc6da0b4e12dbc60d3705e4961b823d3f7026d "resolv: Check for
##     inet_ntop failure in ns_sprintrrf". The last three only touch
##     resolv/ns_print.c; f2f55eac only moves two declarations, from
##     resolv/res_debug.c (-4 lines) to include/resolv.h (+5 lines).
##     Upstream's test for this code is carried with the next patch.
##   * ``glibc-2.42-ns-sprintrrf-rdata.patch`` -- GLIBC-SA-2026-0012
##     (CVE-2026-6238): ns_sprintrrf checks the RDATA length of A6 and LOC
##     records. The advisory names two release-branch commits as the fix:
##     299e1d25c32c5f9ef78ddd6cbfd0c6a09a1f4227, carried in the previous
##     patch (it is also GLIBC-SA-2026-0011's fix), and
##     cb4c62448047c043981deea84e5e01eccf8b36d4 (cherry-pick of master
##     a7b60d23bbb56eaef59f4962e4140062e552600a), then upstream's
##     test for this function, commit
##     296fb7f4a2b35db13efef52609f8efc00291b2a8 (resolv/tst-ns_sprintrr.c,
##     cherry-pick of master 4ba0b79b9596e5a4951cc9eaa1546a55e543e083),
##     which its resolv/Makefile hunk registers (the recipe does not run
##     glibc's test suite). Upstream pairs this fix with
##     GLIBC-SA-2026-0011's: both change ns_sprintrrf.
##   * ``glibc-2.42-regexec-copy-regs.patch`` -- GLIBC-SA-2026-0034
##     (CVE-2026-145112, glibc bug 35136): re_copy_regs register handling
##     when an allocation fails. Commit
##     f972f705f27ec11547f163cdd6e10b5074cc463d (cherry-pick of master
##     99fe2488cf890734b900bc825183f80e59c62fa8), with its test
##     posix/tst-regexec-regs-free.c, which its Makefile hunk registers.
##   * ``glibc-2.42-shift-jisx0213-pending.patch`` -- GLIBC-SA-2026-0019
##     (CVE-2026-77117, glibc bug 34556) and
##     ``glibc-2.42-euc-jisx0213-pending.patch`` -- GLIBC-SA-2026-0020
##     (CVE-2026-80489, glibc bug 34568): the SHIFT_JISX0213 and
##     EUC-JISX0213 decoders reset a pending character. Commits
##     67db60ee152d221782d2ae915268871d3e06a007 and
##     87c2795cf6a7584e351036ab43e74b03ccc54a83 (cherry-picks of master
##     68d94bbe50b7577d48998107d632ef3a0df050e3 and
##     4dafa087ff5fe7df45bd37dc727e988da6b8c935).
##   * ``glibc-2.42-resolv-search-truncation.patch`` -- GLIBC-SA-2026-0021
##     (CVE-2026-8674, glibc bug 31026): resolver search list truncation.
##     Commit c0c8a45dee30c8089822d859575a3ad4324b15ff (cherry-pick of
##     master 506ea57086bfb9ce3daff1c14246a1cb532aba0a), with the cases it
##     adds to resolv/tst-resolv-res_init-skeleton.c, which the registered
##     tests resolv/tst-resolv-res_init and tst-resolv-res_init-thread
##     include.
##   * ``glibc-2.42-nscd-alloca.patch`` -- GLIBC-SA-2026-0016
##     (CVE-2026-89092, glibc bug 34624): nscd's aicache and hstcache use
##     malloc instead of alloca. Commit
##     9ff7ecb4cd1c12c6b8b24653ecf44841fb866be5 (cherry-pick of master
##     cbf59b836645b6ac69ad8c47a560598bc4942ecc); upstream adds no test.
##   * ``glibc-2.42-regex-allocation-failure.patch`` -- GLIBC-SA-2026-0028
##     (CVE-2026-100290, glibc bug 34991): regcomp and regexec array
##     handling when an allocation fails. Commit
##     93816c09e29f356e0ad2871a487f0ae8e0582445 (cherry-pick of master
##     2a605083deb2c26e93b3be9943f5139e932c9f96), with its extension of the
##     registered test posix/tst-regcomp-bracket-free.c.
##   * ``glibc-2.42-glob-allocation-failure.patch`` -- GLIBC-SA-2026-0032
##     (CVE-2026-126765, glibc bug 34993): glob result handling when an
##     allocation fails. Commit cf16a6933ca5cb55928fe39cd3d50530a7a7237f
##     (cherry-pick of master b21dfcc4121b9a1b46e6f3cdafa6994824ed6fb0),
##     with its test posix/tst-glob-nospace.c, which its Makefile hunk
##     registers; its NEWS hunk is left out (release-branch context).
##   * ``glibc-2.42-wordexp-reuse.patch`` -- GLIBC-SA-2026-0003
##     (CVE-2025-15281, glibc bug 33814): wordexp resets the wordexp_t
##     fields with WRDE_REUSE. Commit
##     cbf39c26b25801e9bc88499b4fd361ac172d4125 (cherry-pick of master
##     80cc58ea2de214f85b0a1d902a3b668ad2ecb302), with its test
##     posix/tst-wordexp-reuse.c, which its Makefile hunks register; its
##     NEWS hunk is left out (release-branch context).
##   * ``glibc-2.42-wordexp-tilde.patch`` -- GLIBC-SA-2026-0013
##     (CVE-2026-6791, glibc bug 34091): wordexp tilde expansion of long
##     user names. Commit 7414631f8aec8b9cee1a8311506e1fdcd9b94c0d
##     (cherry-pick of master 07c24f35392b727e6100d33edfdf811a6c68c218),
##     with its test posix/tst-wordexp-tilde.c and its
##     posix/tst-wordexp-tilde.root/ files, which its Makefile hunk
##     registers.
##   * ``glibc-2.42-wordexp-append.patch`` -- GLIBC-SA-2026-0014
##     (CVE-2026-6368, glibc bug 34090): wordexp with WRDE_APPEND keeps the
##     caller's word list when it fails. Commit
##     8be3551ccb4e17e93ad82152de56d2c90de21f97 (cherry-pick of master
##     e2cefe16c37a617df9f11407cb00a272a6098823), with its test
##     posix/tst-wordexp-append.c, which its Makefile hunk registers. The
##     three wordexp patches apply in release-branch order; this one's
##     Makefile hunk needs the line the GLIBC-SA-2026-0003 patch adds.
##   * ``glibc-2.42-ungetwc-wide-stream.patch`` -- GLIBC-SA-2026-0010
##     (CVE-2026-5928, glibc bug 33998): ungetwc uses the wide-character
##     read buffer. Commit b4bca35ab9e76890504c4dbdd5eaf15a93514580
##     (cherry-pick of master ef3bfb5f910011f3780cb06aa47e730035f53285),
##     with its test libio/bug-wgenops-bz33998.c, which its Makefile hunk
##     registers.
##   * ``glibc-2.42-getnetbyaddr-default-network.patch`` --
##     GLIBC-SA-2026-0002 (CVE-2026-0915): the DNS backend's getnetbyaddr
##     query for network 0. Commit 453e6b8dbab935257eb0802b0c97bca6b67ba30e
##     (cherry-pick of master e56ff82d5034ec66c6a78f517af6faa427f65b0b),
##     with the case it adds to the registered resolv/tst-resolv-network.c.
##   * ``glibc-2.42-dns-ptr-record-count.patch`` -- GLIBC-SA-2026-0005
##     (CVE-2026-4437): the DNS backend of gethostbyaddr counts answer
##     records correctly. Commit 8e863fb1c92360520704a69dc948be6bb4a17cb3
##     (cherry-pick of master 9f5f18aab40ec6b61fa49a007615e6077e9a979b),
##     with its test resolv/tst-resolv-dns-section.c, which its Makefile
##     hunks register.
##   * ``glibc-2.42-dns-ptr-hostname-check.patch`` -- GLIBC-SA-2026-0006
##     (CVE-2026-4438): the DNS backend of gethostbyaddr checks the host
##     name it returns. Commit 426378547e6ddead92f28f5558a124eb0821d2f9
##     (cherry-pick of master e10977481f4db4b2a3ce34fa4c3a1e26651ae312),
##     with its test resolv/tst-resolv-invalid-ptr.c, which its Makefile
##     hunks register; their context needs the GLIBC-SA-2026-0005 patch's
##     Makefile change.
##   * ``glibc-2.42-ibm1390-pending.patch`` -- GLIBC-SA-2026-0007
##     (CVE-2026-4046, glibc bug 33980): the IBM1390 and IBM1399 decoders
##     keep a pending character in the conversion state. Commit
##     f13c1bb0f97fbc12a6ba1ab5669ce561ea32b80a (cherry-pick of master
##     d6f08d1cf027f4eb2ba289a6cc66853722d4badc), with its test
##     iconvdata/tst-bug33980.c, which its Makefile hunks register.
##   * ``glibc-2.42-jisx0213-progress-test.patch``: upstream's test for the
##     GLIBC-SA-2026-0019 and -0020 fixes,
##     iconvdata/tst-jisx0213-progress.c, commit
##     0afd4d5feb591512629d5f46ceab310b54a06034 (cherry-pick of master
##     35efcffa97553df071bc37ab31fd7dc2c634e7da), with its
##     iconvdata/Makefile hunks, which register the test and its gconv
##     dependencies. Their context is the line the GLIBC-SA-2026-0007 patch
##     adds, so this patch applies after it.
##   * ``glibc-2.42-ibm1390-combining.patch`` -- GLIBC-SA-2026-0031
##     (CVE-2026-124024, glibc bug 34914): the IBM1390/IBM1399 encoders'
##     check after a combining base. Commit
##     47559c920d1fb3b870589afb98a4b28c90b00765 (cherry-pick of master
##     77fe280828e85ac329e5644e8546440e9c1b0453), with its test
##     iconvdata/tst-iconv-ibm1390.c, which its iconvdata/Makefile hunks
##     register. Their context is the lines the GLIBC-SA-2026-0007 patch and
##     the JISX0213 test patch add, so this patch applies after them, at its
##     place on the release branch; its NEWS hunk is left out
##     (release-branch context).
##   * ``glibc-2.42-uhc-decode-error.patch`` -- GLIBC-SA-2026-0029
##     (CVE-2026-121757, glibc bug 35016): the UHC/CP949 decoder reports an
##     invalid sequence from its original input position. Commit
##     35ddda351d47eefacbae47d2c42674694b0470ec (cherry-pick of master
##     ceaaea8ac1c18c829db40be6cee4895d03d905b3), with its test
##     iconvdata/tst-bug35016.c, which its iconvdata/Makefile hunks
##     register. Their context is the line the GLIBC-SA-2026-0031 patch
##     adds, so this patch applies after it; its NEWS hunk is left out
##     (release-branch context).
##   * ``glibc-2.42-res-noaaaa-overlong.patch`` -- GLIBC-SA-2026-0037
##     (CVE-2026-148716, glibc bug 35140): RES_NOAAAA handling of overlong
##     server responses. Commit 22bacba48f19ed4d61bf840429f0b304429a2c0c
##     (cherry-pick of master 6aa93817a5ed753f1cf00a082b68cab455786452),
##     with its test resolv/tst-resolv-noaaaa-truncated.c, which its
##     resolv/Makefile hunks register. Their context has the lines the
##     GLIBC-SA-2026-0006 patch adds, whose own Makefile change needs the
##     GLIBC-SA-2026-0005 patch's, so this patch applies after both. Its
##     NEWS hunk is left out (release-branch context). The fix's parent
##     commit on the release branch, df784c0c (bug 35149, no advisory), is
##     not needed for this fix to apply or build and is not carried.
##
## Apply order: the five patches listed first, then GLIBC-SA-2026-0001,
## -0009, -0018, -0015 and -0027 in the order of their commits on
## release/2.42/master, then the GLIBC-SA-2026-0022/-0023 fix, then
## GLIBC-SA-2026-0011 with its prerequisites and then GLIBC-SA-2026-0012
## with its test, then the second batch (GLIBC-SA-2026-0034, -0019, -0020,
## -0021, -0016), then the third batch in the order listed above
## (GLIBC-SA-2026-0028, -0032, -0003, -0013, -0014, -0010, -0002, -0005,
## -0006, -0007), and last, in their release-branch order, the test for
## GLIBC-SA-2026-0019/-0020 and the GLIBC-SA-2026-0031, -0029 and -0037
## fixes, whose Makefile hunks need lines the patches before them add. Each
## applies with full context (some at a line offset, none with fuzz).
##
## glibc's test suite does not run in this recipe, so none of the upstream
## tests above runs here.
##
## Known open items (check back by 2027-01-15):
##
##   * GLIBC-SA-2026-0035 (CVE-2026-146837): upstream has published no fix
##     commit yet.
##   * Not applicable to this recipe: GLIBC-SA-2026-0024 (CVE-2026-97399,
##     fix commit e39d4ded3f28903fd2a504da8dfd136bcd285477) affects POWER8
##     only; GLIBC-SA-2026-0004 and -0026 do not affect glibc 2.42;
##     GLIBC-SA-2026-0008 (CVE-2026-5358) was rejected upstream.
##
## Each patch file keeps upstream's author and Signed-off-by, Reviewed-by,
## Tested-by, Suggested-by, Reported-by, Co-authored-by and Assisted-by
## trailers in its header.
##
## ## How the fixes were checked
##
## Neither glibc's test suite nor the catalog tests exercise the fixed
## behaviour (the catalog tests check that each fix is in the patched
## source), so each was checked by hand against a ``repro build`` of this
## recipe (red: an unpatched glibc 2.42, nixpkgs 2.42-100; green: this
## build), with small C programs run through the built dynamic loader:
##
##   * LANGUAGE: with an en_US.UTF-8 locale, a domain bound to a locale
##     directory and a catalog planted beside it, ``LANGUAGE=../planted``
##     makes gettext return the planted translation on the unpatched
##     library and the untranslated message on this build, while
##     ``LANGUAGE=good`` still finds the catalog inside the directory.
##   * OUTPUT_CHARSET: a copy of the program made setgid to a second group
##     of the invoking user (AT_SECURE without root) is run with
##     ``OUTPUT_CHARSET=ANSI_X3.4-1968//TRANSLIT``. On this build the
##     variable is removed and a UTF-8 translation stays UTF-8; on the
##     unpatched library it is kept and the translation is converted.
##   * UHC/CP949: upstream's tst-bug35016 input, ``"\xa2\xe8"``, placed
##     just before an inaccessible page and converted to UTF-8 and
##     UTF-8//IGNORE. This build meets that test's expectations (EILSEQ
##     with the input position unchanged; with //IGNORE exactly the two
##     input bytes consumed); the unpatched library does not.
##   * strfmon: upstream's tst-strfmon-bug34510 call,
##     ``strfmon (buf, 100, "%100n", 1.23)`` with the 100-byte buffer just
##     before an inaccessible page, and (our addition; upstream checks
##     only the 100-byte case) the same field in a 101-byte buffer. This
##     build returns -1 with E2BIG, as that test expects, and then the
##     field right-justified. nixpkgs 2.42-100 already
##     carries this fix, so the red side is nixpkgs 2.42-84, which does
##     not meet the expectation.
##   * ISO-2022-CN-EXT: two cases from the extended upstream test, a lone
##     SO byte (to UTF-8) and "A" followed by SO just before an
##     inaccessible page (to UTF-8//IGNORE). This build gives the
##     expected input positions (0 and 2 bytes consumed); the unpatched
##     library does not.
##   * CP1255: he_IL.CP1255 compiled with this build's localedef from this
##     build's charmap and from the unpatched library's charmap, then
##     ``wcrtomb`` over U+05D0, U+FB2E, 'A' on this build. With the fixed
##     charmap no call writes more than MB_CUR_MAX bytes; with the old one
##     MB_CUR_MAX is lower than what a call writes.
##   * IBM1390/IBM1399: upstream's tst-iconv-ibm1390 input, L"a\x00E6"
##     plus one byte, placed just before an inaccessible page and
##     converted from WCHAR_T. This build meets that test's expectations
##     (EINVAL, 8 bytes consumed, 1 left) for both charsets; the unpatched
##     library does not.
##
##   For the fixes below the red side is a nixpkgs glibc 2.42 build from
##   before each fix reached the branch (nixpkgs 2.42-100 already has the
##   memalign, scanf %mc, ns_sprintrrf (2.42-80), tdelete, fopen, SHIFT and
##   EUC JISX0213 and search list fixes): 2.42-47 for memalign, 2.42-61 for
##   scanf %mc, 2.42-84 for fopen and the JISX0213 and search list checks,
##   and 2.42-100 for wide scanf and regexec.
##
##   * memalign: tst-malloc-too-large's aligned loop, which the fix extends
##     to every power-of-2 alignment, with sizes just below PTRDIFF_MAX and
##     just below SIZE_MAX. On this build every request returns NULL; the
##     unpatched library does not complete the loop.
##   * scanf %mc: tst-vfscanf-bz34008's ``sscanf (input, "%1040mc", &buf)``
##     over 1040 bytes, with libc_malloc_debug.so preloaded and
##     ``MALLOC_CHECK_=3``. On this build the conversion and the free
##     complete; the unpatched library does not complete.
##   * wide scanf: the commit message's ``swscanf (L"abcd", L"%4s", buf)``
##     with ``char buf[5]`` just before an inaccessible page. This build
##     returns 1 with "abcd"; the unpatched library does not complete.
##   * fopen: tst-fopen-ccs-empty's three modes (a blank ccs= value
##     followed by a long mode string, "w,ccs=" and "w,ccs=,"). This build
##     returns NULL with EINVAL for each; the unpatched library does not
##     complete.
##   * regexec (GLIBC-SA-2026-0034): tst-regexec-regs-free's loops, with
##     an interposed allocator that fails one allocation per call and
##     records frees. This build meets that test's expectations; the
##     unpatched library does not.
##   * SHIFT_JISX0213 and EUC-JISX0213 (GLIBC-SA-2026-0019, -0020): as in
##     upstream's tst-jisx0213-progress, a character that decodes to
##     U+304B U+309A, then "A", converted to UCS-4 through a 4-byte output
##     buffer. This build consumes the input in three calls (U+304B
##     U+309A U+0041); the unpatched library repeats U+309A and never
##     consumes the rest (the check stops after 1000 calls).
##   * resolver search list (GLIBC-SA-2026-0021): ``res_init`` with
##     LOCALDOMAIN set to the two search lists of the new
##     tst-resolv-res_init-skeleton cases (a 244-character entry after
##     example.com, and a 256-character first entry). This build returns
##     0; the unpatched library does not complete.
##   * Upstream tests for the third batch and for the RES_NOAAAA
##     (GLIBC-SA-2026-0037), JISX0213 (GLIBC-SA-2026-0019, -0020), UHC
##     (GLIBC-SA-2026-0029) and IBM1390/IBM1399 (GLIBC-SA-2026-0031) fixes:
##     after the build, outside the recipe, upstream's tests for these fixes
##     are run from the build tree one at a time with glibc's ``make test
##     t=<subdir>/<test>`` (tst-wordexp-tilde in glibc's test container,
##     whose root is prepared first): posix/tst-regcomp-bracket-free,
##     posix/tst-glob-nospace, posix/tst-wordexp-reuse,
##     posix/tst-wordexp-tilde, posix/tst-wordexp-append,
##     libio/bug-wgenops-bz33998, resolv/tst-resolv-network,
##     resolv/tst-resolv-dns-section, resolv/tst-resolv-invalid-ptr,
##     iconvdata/tst-bug33980, iconvdata/tst-jisx0213-progress,
##     iconvdata/tst-iconv-ibm1390, iconvdata/tst-bug35016 and
##     resolv/tst-resolv-noaaaa-truncated. Each passes on this build. The
##     same test binaries run against an unpatched glibc 2.42 (nixpkgs
##     2.42-47; tst-wordexp-tilde again in the test container) all fail:
##     tst-regcomp-bracket-free, tst-glob-nospace, tst-wordexp-reuse,
##     tst-wordexp-tilde, tst-wordexp-append, tst-bug33980,
##     tst-iconv-ibm1390 and tst-bug35016 stop with a signal (an abort or a
##     segmentation fault), and the other six report failed checks.
##   * nscd (GLIBC-SA-2026-0016): not checked at run time; that needs a
##     running nscd, so only the presence of the fix is checked.
##   * ns_sprintrrf (GLIBC-SA-2026-0011, -0012): not checked at run time;
##     upstream's test tst-ns_sprintrr is carried and registered but the
##     recipe does not run glibc's test suite, so the build checks lines
##     each fix adds or removes.
##   * tdelete (GLIBC-SA-2026-0018, the stack sizing in tdelete): not
##     checked at run time; upstream adds no test, so only the presence of
##     the fix is checked.
##   * $ORIGIN in AT_SECURE programs: not checked at run time. The loader
##     honours $ORIGIN for such programs only below its trusted system
##     directories (this build's /lib64 and /usr/lib64), so a check needs
##     a setuid or setgid program installed there, which an unprivileged
##     user cannot do; upstream's tst-origin-secure runs in glibc's test
##     container. Only the presence of the fix is checked.
##
## For each patch the build checks the vendored file's sha256, applies it
## with ``git apply`` (all hunks or none, no fuzz), and then checks that a
## line the patch adds is present in the source (and, where a fix only
## removes code, that a line it removes is gone, or, where such a line also
## occurs elsewhere, that it occurs the expected number of times), so a
## hash mismatch, a patch that does not apply, or a ``git apply`` that
## skipped the hunks stops the build.
##
## ## Build shape
##
## The c_cpp_autotools convention (M9.K) reads both the M9.H ``fetch:``
## block and the M9.I ``configureFlags:`` block off this package's
## registries and lowers them into fetch + ``./configure`` + ``make``
## BuildActions. NOTE: glibc's upstream build convention is to run
## ``./configure`` from a SEPARATE build directory (not in-tree); the
## M9.L convention layer will need to wire that knob when the per-
## artifact body lands. The recipe records the artifacts via the
## ``library`` / ``executable`` blocks so the M9.K artifact registry
## already knows what shared objects + the dynamic linker to expect.
##
## ## Artifacts
##
##   * ``libC`` (library)        — ``libc.so.6`` the canonical C runtime
##                                  library every glibc binary links
##                                  against.
##   * ``libM`` (library)        — ``libm.so.6`` the math library every
##                                  float-using binary links against.
##   * ``libPthread`` (library)  — ``libpthread.so.0`` the POSIX
##                                  threads library (since 2.34 a
##                                  back-compat stub forwarding into
##                                  libc.so.6 but still a separate
##                                  SONAME).
##   * ``libDl`` (library)       — ``libdl.so.2`` the dynamic-loader
##                                  ABI library (same 2.34 fold-in
##                                  caveat as libpthread).
##   * ``libRt`` (library)       — ``librt.so.1`` the POSIX real-time
##                                  library (clocks + timers +
##                                  message queues; same 2.34 fold-in
##                                  caveat).
##   * ``libCrypt`` (library)    — ``libcrypt.so.1`` the password-
##                                  hashing library (crypt() family).
##                                  Note: glibc 2.42 still ships libcrypt
##                                  in-tree but the longer-term plan
##                                  upstream is to migrate to libxcrypt
##                                  (out-of-tree); v1 uses the in-tree
##                                  build.
##   * ``ldso`` (executable)     — ``/lib64/ld-linux-x86-64.so.2`` the
##                                  dynamic linker the kernel hands every
##                                  dynamically-linked ELF at exec time.
##                                  Registered as an executable artifact
##                                  because it IS executable (the kernel
##                                  exec()'s it directly) — distinct from
##                                  the libraries that the linker
##                                  resolves.
##
## ## Configurables
##
## v1 ships NO configurables — the configure flags are hardcoded to the
## modern-desktop baseline per the task brief:
##
##   * ``--disable-werror``           — turn off ``-Werror`` so a host
##                                       gcc version newer than the
##                                       tested-by-upstream set doesn't
##                                       fail the build on new warnings.
##   * ``--enable-bind-now``          — link the dynamic libraries with
##                                       ``BIND_NOW`` so symbol
##                                       resolution happens at load time
##                                       (eliminates the lazy-binding
##                                       JIT-shaped attack surface).
##   * ``--enable-stack-protector=strong``
##                                    — enable the gcc stack-smashing
##                                       protector at "strong" level
##                                       across glibc's own internal
##                                       code (modern hardening).
##   * ``--enable-kernel=4.19``       — set the minimum supported kernel
##                                       at 4.19 (LTS branch covering
##                                       every supported host); skip the
##                                       compatibility paths for older
##                                       kernels.
##   * ``--without-selinux``          — skip the libselinux dependency
##                                       (v1 desktop is non-SELinux; the
##                                       Plasma/GNOME stacks use
##                                       PolicyKit + AppArmor instead).

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

type
  UpstreamPatch* = object
    ## A vendored upstream commit (see the header above): the recipe-relative
    ## patch file, its sha256, and lines the patch adds, each with the
    ## source-relative file that must contain it once the patch applied;
    ## ``removedLines`` are lines a fix removes, which must then be absent;
    ## ``countedLines`` are lines that must then occur exactly the given
    ## number of times (for a line that also occurs outside the fix, or
    ## that a fix adds in more than one place).
    file*: string
    sha256*: string
    addedLines*: seq[(string, string)]
    removedLines*: seq[(string, string)]
    countedLines*: seq[(string, string, int)]

const
  UpstreamPatches* = [
    UpstreamPatch(
      file: "patches/glibc-2.42-language-path.patch",
      sha256: "4dd54c42655433e597a39daaef4bab362a64fd502772605c1d5fba3684e811eb",
      addedLines: @[
        ("intl/dcigettext.c", "|| strcmp (single_locale, \"..\") == 0)")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-output-charset-secure.patch",
      sha256: "1a3f5ab7dd33b2ac8f7929ba990d0769f3d475cf3c3d78dd8a07ca4c4b499ad7",
      addedLines: @[
        ("sysdeps/generic/unsecvars.h", "\"OUTPUT_CHARSET\\0\""),
        ("intl/dcigettext.c",
         "= __libc_secure_getenv (\"OUTPUT_CHARSET\");")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-strfmon-justification.patch",
      sha256: "6f6a8dcb3aa770dad521ee788307af54a5dd68fca2e95b378314d0432c5e8561",
      addedLines: @[
        ("stdlib/strfmon_l.c", "size_t pad_width = width - written_width;"),
        ("stdlib/strfmon_l.c",
         "memmove (startp + pad_width, startp, written_width);")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-cp1255-mb-cur-max.patch",
      sha256: "c01490b8663ceca18a2d3e0b44c0e15e79152e35096410f95de0854e0db7c137",
      addedLines: @[
        ("localedata/charmaps/CP1255", "<mb_cur_max> 3"),
        ("localedata/charmaps/CP1258", "<mb_cur_max> 2")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-iso-2022-cn-ext-so.patch",
      sha256: "acba95472db5214a41a253328c933dd2df6145de2a7d4bb97a308a14d63f8b5a",
      addedLines: @[
        ("iconvdata/iso-2022-cn-ext.c",
         "treat such a lone SO as an illegal sequence.")],
      # The fix moves "++inptr;" after the error handler: one removed, one
      # added, so the count stays 3 only with both hunks.
      countedLines: @[("iconvdata/iso-2022-cn-ext.c", "++inptr;", 3)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-memalign-alignment.patch",
      sha256: "0f4b440adfb6b3462c4754543b398437a5406128daf0a53dba9e4367beeea4b3",
      addedLines: @[
        ("malloc/malloc.c", "if (nb == 0 || alignment > PTRDIFF_MAX)"),
        ("malloc/malloc.c",
         "power of 2, so it tops out at (PTRDIFF_MAX >> 1) + 1")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-scanf-mc-allocation.patch",
      sha256: "bc9073cd72733aba5f8c0e566adc2d6096ec7f76a3275e3e9d014f64522541bd",
      # The fix's line, in each of its three hunks.
      countedLines: @[
        ("stdio-common/vfscanf-internal.c",
         "= strsize + (strsize >= width ? width : strsize);", 3)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-tdelete-stack.patch",
      sha256: "c7384cb10602b0f18a4dd94a348f78bbdca07b1211c37c8dde3339f138c977bd",
      addedLines: @[
        ("misc/tsearch.c", "enum { stacksize = 2 * UINTPTR_WIDTH };"),
        ("misc/tsearch.c", "#include <stdint.h>")],
      removedLines: @[
        ("misc/tsearch.c", "newstack = alloca (sizeof (node *) * stacksize);")],
      countedLines: @[
        ("misc/tsearch.c", "assert (sp < stacksize);", 4)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-fopen-ccs-empty.patch",
      sha256: "6df3f505544942ec0d6b7a02837a0a2a296a5ecf554c705103226e16711deba1",
      addedLines: @[
        ("libio/fileops.c",
         "if (ccs[2] == '\\0' || __wcsmbs_named_conv (&fcts, ccs) != 0)")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-wscanf-terminator.patch",
      sha256: "4c3d08b2eb0ed8dc6f0b0ed39bde44422408d4635cf09b8ccc196d2195bc3bb2",
      addedLines: @[
        ("stdio-common/vfscanf-internal.c",
         "if ((flags & MALLOC) && str - *strptr + n > strsize)")],
      removedLines: @[
        ("stdio-common/vfscanf-internal.c",
         "newstr = (char *) realloc (*strptr, strleng + n + 1);"),
        ("stdio-common/vfscanf-internal.c", "strsize = strleng + n + 1;")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-origin-secure.patch",
      sha256: "8146774194a106bf3181cd93628c3f94b3638001e2ffa4f35dce74c2d9e8895d",
      addedLines: @[
        ("elf/dl-load.c", "#include <dl-path-normalize.h>"),
        ("elf/dl-load.c", "path_is_trusted (const char *npath, size_t nlen)"),
        ("elf/dl-load.c", "size_t nlen = _dl_normalize_path (result);"),
        ("elf/dl-path-normalize.h", "_dl_normalize_path (char *path)")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-ns-sprintrrf-unknown.patch",
      sha256: "0c71be8b11bb2dee49a971dfa0cbbb43b7854e4b03448e6484311f324cf4b69a",
      addedLines: @[
        ("include/resolv.h", "extern const struct res_sym __p_class_syms[];"),
        # 509d819c's last ns_print.c hunk (the RR format error comment).
        ("resolv/ns_print.c", "comment = \" ; RR format error\";"),
        # The fix itself only removes code; git apply takes the patch as a
        # whole, so a line an earlier commit in it adds shows it applied.
        ("resolv/ns_print.c",
         "addsym (const struct res_sym *syms, int number, const char *prefix,"),
        ("resolv/ns_print.c",
         "T (addsym (__p_class_syms, class, \"CLASS\", &buf, &buflen));"),
        ("resolv/ns_print.c",
         "if (inet_ntop (AF_INET6, rdata, buf, buflen) == NULL)"),
        ("resolv/ns_print.c",
         "if (inet_ntop (AF_INET6, &a, buf, buflen) == NULL)")],
      # The fix's own change (299e1d25): the per-type TSIG and OPT formatting
      # is gone (one check per hunk of the fix).
      removedLines: @[
        ("resolv/ns_print.c", "case ns_t_tsig: {"),
        ("resolv/ns_print.c", "case ns_t_opt: {"),
        ("resolv/res_debug.c", "libresolv_hidden_proto (__p_class_syms)"),
        ("resolv/res_debug.c", "libresolv_hidden_proto (__p_type_syms)"),
        ("resolv/ns_print.c", "char errbuf[40];")],
      countedLines: @[
        ("resolv/ns_print.c",
         "if (inet_ntop (AF_INET, rdata, buf, buflen) == NULL)", 2)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-ns-sprintrrf-rdata.patch",
      sha256: "b69bf0c27af2b43bee53da27063b331cc9dacd87c2ad38255a091c2c37fc35f8",
      addedLines: @[
        ("resolv/ns_print.c", "unsigned int bytelen = sizeof(a) - pbyte;"),
        # cb4c6244's LOC hunk.
        ("resolv/ns_print.c", "if (rdlen != 16)")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-regexec-copy-regs.patch",
      sha256: "4b08c23708cde4f6667b6578f7b5e74f38e86c3b3dc93c3e46d81f48d4f93c6d",
      addedLines: @[
        ("posix/regexec.c", "if (new_start != NULL)"),
        ("posix/regexec.c", "regs->start = NULL;")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-shift-jisx0213-pending.patch",
      sha256: "37920982888e5b51790035a57936e1bc21a683a43235be3984c2f5de4a0a800d",
      addedLines: @[
        ("iconvdata/shift_jisx0213.c",
         "/* There was a pending character.  Clear it.  */")],
      # The fix's own line also occurs twice before the patch.
      countedLines: @[("iconvdata/shift_jisx0213.c", "*statep = 0;", 3)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-euc-jisx0213-pending.patch",
      sha256: "38c4b6e839ffea323e9cdc385fad13f5dbc2fb6f0c6704a53c90960097e58eb0",
      addedLines: @[
        ("iconvdata/euc-jisx0213.c",
         "/* There was a pending character.  Clear it.  */")],
      # The fix's own line also occurs twice before the patch.
      countedLines: @[("iconvdata/euc-jisx0213.c", "*statep = 0;", 3)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-resolv-search-truncation.patch",
      sha256: "d88db1fdb9c6ad8042c5ecfb58b6a654a69d6dd52deed85c2db34f3e94305167",
      addedLines: @[
        ("resolv/resolv_conf.c", "> sizeof (resp->defdname)));"),
        ("resolv/resolv_conf.c",
         "|| (search_list_size + strlen (conf->search_list[i]) + 1")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-nscd-alloca.patch",
      sha256: "8aabfd8ef5184241aaa6ad1bd068ea4e64732a992ce230ed58c934c55a62bc1f",
      addedLines: @[
        ("nscd/aicache.c", "void *dataset_alloc = NULL;"),
        ("nscd/hstcache.c", "void *dataset_alloc = NULL;"),
        ("nscd/aicache.c", "if (dataset != NULL && dataset_alloc == NULL)"),
        ("nscd/hstcache.c", "uint32_t *h_aliases_len = NULL;"),
        ("nscd/hstcache.c", "if (h_aliases_len == NULL)"),
        ("nscd/hstcache.c", "dataset_alloc = dataset;"),
        ("nscd/hstcache.c", "if (dataset_alloc == NULL)")],
      removedLines: @[
        ("nscd/aicache.c", "alloca_used = true;"),
        ("nscd/aicache.c", "alloca_used = false;"),
        ("nscd/aicache.c", "allocated on the stack and need not be freed.  */"),
        ("nscd/hstcache.c", "#include <alloca.h>"),
        ("nscd/hstcache.c", "alloca_used = false;"),
        ("nscd/hstcache.c",
         "allocated on the stack and need not be freed.  */")],
      countedLines: @[
        ("nscd/aicache.c", "free (dataset_alloc);", 2),
        ("nscd/hstcache.c", "free (h_aliases_len);", 3),
        ("nscd/hstcache.c", "if (h_aliases_cnt > 0)", 2),
        ("nscd/hstcache.c", "dataset_alloc = NULL;", 3)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-regex-allocation-failure.patch",
      sha256: "fd3d2d5660e44c27857721de6fa2b216604dfa6f6ab98b8c0954cd3b4ff55951",
      addedLines: @[("posix/regex_internal.c", "if (new_eclosures != NULL)")],
      # The fix adds each regcomp.c line twice (one copy is in code built
      # only without _LIBC), and its regexec.c hunk only removes lines; the
      # removed re_free call stays once elsewhere in regexec.c.
      countedLines: @[
        ("posix/regcomp.c", "if (new_array_start != NULL)", 2),
        ("posix/regcomp.c", "if (new_array_end != NULL)", 2),
        ("posix/regexec.c", "re_free (mctx->bkref_ents);", 1)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-glob-allocation-failure.patch",
      sha256: "466476c6e5ef7efdc31ee2406458ad1f5c7a7417e2d3420c603c9ddb8d16b18d",
      addedLines: @[
        ("posix/glob.c",
         "original ones after them, so the caller can free all of them with")],
      removedLines: @[("posix/glob.c", "free (array[--i]);")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-wordexp-reuse.patch",
      sha256: "1eefec80a7c7d85f1ce3ae7adf04a66ba70bbdec853eb1d8be89c1b967c11688",
      addedLines: @[("posix/wordexp.c", "old_word.we_wordc = 0;")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-wordexp-tilde.patch",
      sha256: "d17907e98dd48faa36b8a335c5ba0536484947a3bf522651af1ea793e9ff2d59",
      addedLines: @[
        ("posix/wordexp.c", "size_t userlen = i - (1 + *offset);")],
      removedLines: @[("posix/wordexp.c", "strndupa (&words[1 + *offset]")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-wordexp-append.patch",
      sha256: "85a3b99a43ddc570450504dce232ae5e27edcb06931038be87e02ed747981be3",
      # A line from each hunk of the fix.
      addedLines: @[
        ("posix/wordexp.c", "#include <intprops.h>"),
        ("posix/wordexp.c", "char **saved_wordv = NULL;"),
        ("posix/wordexp.c",
         "memcpy (dup, pwordexp->we_wordv, num_p * sizeof *dup);"),
        ("posix/wordexp.c", "pwordexp->we_wordv = saved_wordv;")],
      # Two hunks each replace one "return error;"; another adds a second
      # copy of the w_addword line.
      countedLines: @[
        ("posix/wordexp.c", "return error;", 13),
        ("posix/wordexp.c", "error = w_addword (pwordexp, word);", 2)]),
    UpstreamPatch(
      file: "patches/glibc-2.42-ungetwc-wide-stream.patch",
      sha256: "7fbfb05fb6c07a9c0bf756e28c9bad0fe219ce1bbbdb950978fce3a85a04e961",
      addedLines: @[
        ("libio/wgenops.c",
         "&& (wint_t) fp->_wide_data->_IO_read_ptr[-1] == c)")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-getnetbyaddr-default-network.patch",
      sha256: "097efbcd62b51368a52f927653eff426ed0d5f29dd0c7af6429f3936a2e56804",
      addedLines: @[
        ("resolv/nss_dns/dns-network.c",
         "strcpy (qbuf, \"0.0.0.0.in-addr.arpa\");")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-dns-ptr-record-count.patch",
      sha256: "15dc49f84ed09711af02659e81fb99eaa843a636fa8738d5c5a8ccc4b06a15eb",
      # The line the fix adds is already elsewhere in dns-host.c, so the
      # fix is checked by the loop it replaces being gone.
      addedLines: @[
        ("resolv/Makefile",
         "$(objpfx)tst-resolv-dns-section: $(objpfx)libresolv.so")],
      removedLines: @[("resolv/nss_dns/dns-host.c", "while (ancount > 0)")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-dns-ptr-hostname-check.patch",
      sha256: "953131cc3b302f840baa8c836f505b98f0d148a88f04c87262ac80dd7e336fe2",
      addedLines: @[
        ("resolv/nss_dns/dns-host.c", "|| !__res_binary_hnok (name_buffer)")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-ibm1390-pending.patch",
      sha256: "de0020dfa681afe6da6f4a1f1fd692dae1f3e1dda922adddbc76e968d9e18780",
      # A line from each hunk of the fix.
      addedLines: @[
        ("iconvdata/ibm1364.c",
         "uint32_t ch = data->__statep->__count >> 7;"),
        ("iconvdata/ibm1364.c", "a pending UCS-4 code point if non-zero.  */"),
        ("iconvdata/ibm1364.c", "curcs |= cmbp->res2 << 7;"),
        ("iconvdata/ibm1364.c",
         "/* Remove the pending character, but preserve state bits.  */")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-jisx0213-progress-test.patch",
      sha256: "04cfe4459abc60ba93c24f2ab7f81afcd6bc3afd3b657206724df8c0e93a80ee",
      addedLines: @[
        ("iconvdata/tst-jisx0213-progress.c",
         "on retry, so that the conversion makes progress and terminates.  */"),
        ("iconvdata/Makefile", "$(objpfx)tst-jisx0213-progress.out:")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-ibm1390-combining.patch",
      sha256: "bb1863f202832197274afeff8e63877e5171566d096fd004b3db1213a1557067",
      addedLines: @[
        ("iconvdata/ibm1364.c",
         "if (cmbp->res1 == ch && inend - inptr >= 8)"),
        ("iconvdata/Makefile", "$(objpfx)tst-iconv-ibm1390.out:")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-uhc-decode-error.patch",
      sha256: "1ac5c2b444ef4a0206c0253cb655869faa1a42c5b1ce29cb7986d42d2cb99612",
      addedLines: @[
        ("iconvdata/uhc.c", "const unsigned char *oldinptr = inptr;"),
        ("iconvdata/uhc.c", "inptr = oldinptr;"),
        ("iconvdata/Makefile", "$(objpfx)tst-bug35016.out:")]),
    UpstreamPatch(
      file: "patches/glibc-2.42-res-noaaaa-overlong.patch",
      sha256: "83f64e7cfffee33f8e8a8f22ceca0e7593de1419826403320cb760039ff4c9ac",
      addedLines: @[
        ("resolv/res-noaaaa.c", "assert (ret >= sizeof (HEADER));"),
        ("resolv/Makefile",
         "$(objpfx)tst-resolv-noaaaa-truncated: $(objpfx)libresolv.so"),
        ("resolv/res-noaaaa.c", "#include <assert.h>")]),
  ]

proc shellSingleQuoted(text: string): string =
  "'" & text.replace("'", "'\\''") & "'"

proc upstreamPatchCommands*(): seq[string] =
  ## The constructor runs ``srcPatches`` as ``set -e; cmd; cmd; ...`` from
  ## the recipe root, so every check is its own ``;``-terminated command:
  ## a check joined with ``&&`` would not stop the script when it failed.
  ## git runs without inherited repository variables and with discovery
  ## stopped above the source tree. A path that git cannot take as a
  ## ceiling (one containing ':') lets it find an enclosing repository
  ## and silently skip the hunks; the added-line checks then fail.
  for patch in UpstreamPatches:
    result.add("printf '%s  %s\\n' " & patch.sha256 & " " & patch.file &
      " | sha256sum -c --quiet -")
    result.add("env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE " &
      "-u GIT_OBJECT_DIRECTORY -u GIT_ALTERNATE_OBJECT_DIRECTORIES " &
      "-u GIT_COMMON_DIR -u GIT_NAMESPACE -u GIT_CONFIG_PARAMETERS " &
      # GIT_CONFIG_KEY_<n>/VALUE_<n> are read only up to GIT_CONFIG_COUNT.
      "GIT_CONFIG_COUNT=0 " &
      "GIT_CEILING_DIRECTORIES=\"$(dirname \"$(cd ./src && pwd -P)\")\" " &
      "GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null " &
      "git -C ./src apply -p1 --whitespace=nowarn \"$PWD\"/" & patch.file)
    for (file, line) in patch.addedLines:
      result.add("grep -qF -- " & shellSingleQuoted(line) & " ./src/" & file)
    # `test` (not `! grep`): set -e ignores the status of a `!` command.
    for (file, line) in patch.removedLines:
      result.add("test \"$(grep -cF -- " & shellSingleQuoted(line) &
        " ./src/" & file & ")\" = 0")
    for (file, line, count) in patch.countedLines:
      result.add("test \"$(grep -cF -- " & shellSingleQuoted(line) &
        " ./src/" & file & ")\" = " & $count)

# ---------------------------------------------------------------------------
# Package declaration
# ---------------------------------------------------------------------------

package glibcSource:
  ## From-source glibc — forty-second M9.H/I/K production recipe and
  ## the LARGEST single from-source artifact set (SEVEN artifacts:
  ## six libraries + one executable for the dynamic linker). Closes
  ## the foundation tier on the C-library side; the R5/R6 bootstrap
  ## glibc-2.42 wrappers under ``recipes/bootstrap/tcc-chain/``
  ## continue to cover the lift-from-hex0 chain while THIS recipe
  ## covers everything downstream of the lifted gcc.
  ##
  ## Tier-2b c_cpp_autotools convention consumer: the convention layer
  ## reads the ``fetch:`` block (registered via ``registeredFetchSpec``)
  ## and the ``configureFlags:`` block (registered via
  ## ``registeredBuildFlags`` on the ``"configure"`` channel) and
  ## lowers them into fetch + configure BuildActions wired with the
  ## right URL + hash + flags.

  versions:
    ## Pinned upstream tag. ``sourceUrl`` records the canonical
    ## ftp.gnu.org release tarball URL so a future maintainer running
    ## ``repro update-source`` can re-fetch from upstream; the live
    ## ``fetch:`` block below points at the hash-pinned upstream release.
    ##
    ## ``sourceRepository`` points at the canonical sourceware.org
    ## git mirror that hosts the glibc source tree.
    "2.42":
      sourceRevision = "glibc-2.42"
      sourceUrl = "https://ftp.gnu.org/gnu/glibc/glibc-2.42.tar.xz"
      sourceRepository = "https://sourceware.org/git/glibc.git"

  fetch:
    ## Canonical upstream release tarball. The content hash is the source
    ## identity and permits deterministic reuse from the shared cache.
    url: "https://ftp.gnu.org/gnu/glibc/glibc-2.42.tar.xz"
    sha256: "d1775e32e4628e64ef930f435b67bb63af7599acb6be2b335b9f19f16509f17f"
    extractStrip: 1

  nativeBuildDeps:
    ## autoconf generates the upstream ``configure`` script when the
    ## release tarball ships a stale ``configure.ac``.
    "autoconf"
    ## make is the build-system driver — the c_cpp_autotools convention's
    ## compile action invokes ``make`` after ``./configure``.
    "make"
    ## gcc is the host C toolchain — glibc requires a working
    ## C compiler + binutils for the assembly fast-paths in the
    ## memcpy / memset / strlen / atomic-builtin layer.
    "gcc >=11"
    ## binutils provides the assembler + linker glibc's own build
    ## invokes for its hand-rolled assembly translation units.
    "binutils >=2.39"
    ## bison is required by the build for the parser-generator passes
    ## in the localedef / iconv tools.
    "bison >=3.0"
    ## configure requires GNU awk; config.status compares generated files.
    "awk"
    "diff"
    ## `make install` compresses the localedata charmaps with `gzip -9n`
    ## (localedata/Makefile); without it the install stops with Error 127.
    "gzip"
    ## python is required by the build for the misc/syscall-list code
    ## generators glibc 2.x switched to in the 2.32 cut.
    "python3 >=3.9"
    ## The vendored upstream patches: sha256sum checks each against its
    ## recorded hash, `git apply` applies it (all hunks or none, no fuzz)
    ## under `env` with repository variables removed (`dirname` names the
    ## discovery ceiling), and grep checks that its added lines are present.
    "sha256sum"
    ## 2.32 is the first git that reads GIT_CONFIG_COUNT, which the patch
    ## commands set to 0 to drop inherited command-line configuration.
    "git >=2.32"
    "env"
    "dirname"
    "grep"

  buildDeps:
    ## Linux kernel headers — glibc's syscall layer pulls
    ## ``<linux/*>`` headers from the host kernel-headers package.
    "linux-headers >=4.19"

  config:
    ## No prefix lifted from `configureFlags:`; flags inlined in the `build:` block.
    discard
  library libC:
    ## ``libc.so.6`` — the canonical C runtime library every glibc
    ## binary links against. Since glibc 2.34 also absorbs the
    ## libpthread + libdl + librt + libutil + libanl ABIs into a single
    ## shared object; the separate SONAMEs (libpthread.so.0 etc.) ship
    ## as compatibility forwarders. v1 records the artifact only.
    discard

  library libM:
    ## ``libm.so.6`` — the math library every floating-point-heavy
    ## binary links against (sin / cos / sqrt / pow / exp / log /
    ## expm1 / log1p / atan2 / hypot / fma / round / floor / ceil).
    ## v1 records the artifact only.
    discard

  library libPthread:
    ## ``libpthread.so.0`` — the POSIX threads library. Since glibc
    ## 2.34 this is a back-compat stub forwarding into libc.so.6 but
    ## the SONAME stays for binary back-compat. v1 records the
    ## artifact only.
    discard

  library libDl:
    ## ``libdl.so.2`` — the dynamic-loader ABI library (dlopen /
    ## dlsym / dlclose / dlerror / dladdr). Same 2.34 fold-in caveat
    ## as libpthread — the SONAME ships as a back-compat forwarder.
    ## v1 records the artifact only.
    discard

  library libRt:
    ## ``librt.so.1`` — the POSIX real-time library (clock_gettime /
    ## clock_nanosleep / timer_create / shm_open / mq_*). Same 2.34
    ## fold-in caveat as libpthread + libdl. v1 records the artifact
    ## only.
    discard

  library libCrypt:
    ## ``libcrypt.so.1`` — the password-hashing library (crypt /
    ## crypt_r). Note: the longer-term upstream plan is to migrate
    ## to libxcrypt (out-of-tree) but v1 uses glibc 2.42's in-tree
    ## libcrypt. The libxcrypt migration would be a future per-distro
    ## variant. v1 records the artifact only.
    discard

  executable ldso:
    ## ``/lib64/ld-linux-x86-64.so.2`` — the dynamic linker the kernel
    ## hands every dynamically-linked ELF at exec time. Registered as
    ## an executable artifact because it IS executable (the kernel
    ## exec()'s it directly when the ELF interpreter field points at
    ## it); distinct from the libraries the linker itself resolves.
    ## v1 records the artifact only.
    discard

  build:
    ## M9.R.5b — explicit `build:` block constructed from the lifted `config:` values + the inlined verbatim flags. Calls the M9.R.2b high-level `autotools_package(...)` constructor.
    setCurrentOwningPackageOverride("glibcSource")
    try:
      let opts = @[
        "--disable-werror",
        "--enable-bind-now",
        "--enable-stack-protector=strong",
        "--enable-kernel=4.19",
        "--without-selinux",
      ]
      # glibc probes and configures its own hardening. Nix's compiler wrapper
      # otherwise injects _FORTIFY_SOURCE into every compiler invocation,
      # which conflicts with glibc's fortified inline declarations.
      let glibcBuildEnv = @[
        # Use the canonical tool name; configure still verifies GNU awk.
        ("AWK", "awk"),
        # The linux-headers dependency makes CFLAGS nonempty, so glibc's
        # configure script does not add its usual -O2 default. glibc rejects
        # unoptimized builds; CPPFLAGS retains the injected header path.
        ("CFLAGS", "-O2 -g"),
        ("NIX_HARDENING_ENABLE",
         "bindnow format libcxxhardeningfast pic relro " &
         "stackclashprotection strictflexarrays1 strictoverflow " &
         "zerocallusedregs"),
      ]
      # Upstream fixes first (SEC-830; see the header), then the ldconfig
      # transformation.
      let glibcSourcePatches = upstreamPatchCommands() & @[
        # Upstream intentionally builds ldconfig as a static utility. ReproOS
        # runs it while composing the image, where a dynamic main executable
        # lets io-mon observe the complete cache-generation closure. Keep the
        # version-specific source transformation guarded and reviewable.
        "python3 ./patches/enable-dynamic-ldconfig.py ./src",
      ]
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = opts,
        # The elf makefile generates included test descriptions while make is
        # still loading it. Ensure the redirect destination exists before a
        # clean parallel build enters the elf subdirectory.
        postConfigureCommands = @["mkdir -p elf"],
        srcPatches = glibcSourcePatches,
        extraEnv = glibcBuildEnv)
      discard pkg.library("libC")
      discard pkg.library("libM")
      # glibc 2.34 folded libpthread, libdl, and librt into libc, while libcrypt
      # is maintained separately. The complete install mirror below carries the
      # compatibility linker scripts and runtime objects that this glibc ships.
      # The dynamic linker installs below /lib64 rather than a bin directory.
      # Preserve it through the complete install mirror; the declared ldso
      # artifact remains available for typed dependency metadata.
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## TODO(M9.R.5b): derive runtime closure from pkg-config /
    ## DT_NEEDED inspection of the linked artifacts. Empty until
    ## the M9.R.5b per-recipe pass populates per-output ELF
    ## interrogation.
    discard

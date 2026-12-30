#!/bin/sh
# Every gate in this repo is planted with its own fault and must go red, must
# stay green on something that is not a fault, and must refuse to report
# success when its subject is missing.
#
# A gate that cannot fail is worse than no gate: it is a green light nobody
# checks. This script is the check on the checks.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fails=0

red() { # red <name> <command...>: the command MUST fail
	name=$1; shift
	if "$@" >"$work/out" 2>&1; then
		echo "TOOTHLESS: $name stayed green on a planted fault"; fails=$((fails + 1))
	else
		echo "ok (red on fault): $name"
	fi
}

flip() { # flip <file> <offset>: change one byte in place, whatever it held
	b=$(od -An -tu1 -j "$2" -N1 "$1" | tr -d ' ')
	printf "\\$(printf '%03o' $((b ^ 1)))" | dd of="$1" bs=1 seek="$2" conv=notrunc 2>/dev/null
}

green() { # green <name> <command...>: the command MUST pass
	name=$1; shift
	if "$@" >"$work/out" 2>&1; then
		echo "ok (green on good):  $name"
	else
		echo "FALSE ALARM: $name went red on a good tree:"; sed 's/^/    /' "$work/out"; fails=$((fails + 1))
	fi
}

# ---- gate: scenarios name tests that exist -----------------------------------
green "scenarios-bound, real tree" sh scripts/scenarios-bound.sh

# A scenario naming a test nobody wrote.
cp -R features "$work/features.bak"
printf '\n  Scenario: a promise with nothing behind it\n    # -> TestNobodyEverWroteThis\n' >>features/ingress.feature
red "scenarios-bound, scenario without a test" sh scripts/scenarios-bound.sh
rm -rf features && mv "$work/features.bak" features

# And the failure this gate was written after: no subjects at all must be an
# error, not a pass. A check that measured nothing must never say OK.
mkdir -p "$work/empty/features" "$work/empty/scripts" "$work/empty/internal"
cp scripts/scenarios-bound.sh "$work/empty/scripts/"
: >"$work/empty/features/none.feature"
red "scenarios-bound, nothing to measure" sh "$work/empty/scripts/scenarios-bound.sh"

# ---- gate: the packaged binary is really that architecture -------------------
# Built here rather than mocked: the gate reads ELF bytes, so a fake file would
# test the fake.
GOOS=linux GOARCH=arm64 go build -o "$work/netryx.arm64" ./cmd/netryx
GOOS=linux GOARCH=amd64 go build -o "$work/netryx.amd64" ./cmd/netryx
green "elf-arch, right arch"        sh scripts/elf-arch.sh "$work/netryx.arm64" arm64
red   "elf-arch, wrong arch"        sh scripts/elf-arch.sh "$work/netryx.amd64" arm64
printf 'not an elf at all' >"$work/notelf"
red   "elf-arch, not a binary"      sh scripts/elf-arch.sh "$work/notelf" arm64
red   "elf-arch, subject missing"   sh scripts/elf-arch.sh "$work/gone" arm64

# ---- gate: the package is a package -----------------------------------------
# Built here from the real tree rather than mocked: the check reads the tree
# and the file together, and a fake of either would test the fake.
if [ -d build/aarch64_cortex-a53/tree ] && ls build/aarch64_cortex-a53/*.apk >/dev/null 2>&1; then
	real_tree=build/aarch64_cortex-a53/tree
	real_pkg=$(ls -S build/aarch64_cortex-a53/*.apk | head -1)
	# The data packs are checked by tools/datapack; built once here rather
	# than compiled again by every run below.
	go build -o "$work/datapack" ./tools/datapack
	export NETRYX_DATAPACK="$work/datapack"
	green "package-sane, real package"   sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	printf 'not a package' >"$work/tiny.apk"
	red   "package-sane, empty package"  sh scripts/package-sane.sh "$real_tree" "$work/tiny.apk"
	cp -R "$real_tree" "$work/tree"
	rm -f "$work/tree/etc/init.d/netryx"
	red   "package-sane, tree missing the service" sh scripts/package-sane.sh "$work/tree" "$real_pkg"
	cp -R "$real_tree" "$work/tree2"
	rm -f "$work/tree2/lib/upgrade/keep.d/netryx"
	red   "package-sane, history not kept across sysupgrade" sh scripts/package-sane.sh "$work/tree2" "$real_pkg"
	cp -R "$real_tree" "$work/tree3"
	rm -f "$work/tree3/usr/share/rpcd/acl.d/netryx.json"
	red   "package-sane, no rpcd ACL for the login" sh scripts/package-sane.sh "$work/tree3" "$real_pkg"
	cp -R "$real_tree" "$work/tree4"
	rm -f "$work/tree4/usr/libexec/rpcd/netryx"
	red   "package-sane, no rpcd plugin for the ubus object" sh scripts/package-sane.sh "$work/tree4" "$real_pkg"
	cp -R "$real_tree" "$work/tree4b"
	printf '#!/bin/sh\nexec /usr/sbin/netryx serve "$@"\n' >"$work/tree4b/usr/libexec/rpcd/netryx"
	red   "package-sane, rpcd plugin runs something else" sh scripts/package-sane.sh "$work/tree4b" "$real_pkg"
	cp -R "$real_tree" "$work/tree4d"
	{ printf '#!/bin/sh\nrm -f /etc/config/netryx\n'; tail -n +2 package/netryx/files/netryx.rpcd; } >"$work/tree4d/usr/libexec/rpcd/netryx"
	red   "package-sane, rpcd plugin does more than run netryx rpcd" sh scripts/package-sane.sh "$work/tree4d" "$real_pkg"
	cp -R "$real_tree" "$work/tree4c"
	chmod 0644 "$work/tree4c/usr/libexec/rpcd/netryx"
	red   "package-sane, rpcd plugin not executable" sh scripts/package-sane.sh "$work/tree4c" "$real_pkg"
	cp -R "$real_tree" "$work/tree4e"
	rm -f "$work/tree4e/usr/libexec/rpcd/luci.netryx"
	red   "package-sane, no LuCI handoff plugin" sh scripts/package-sane.sh "$work/tree4e" "$real_pkg"
	cp -R "$real_tree" "$work/tree4f"
	printf '{"luci-app-netryx":{"read":{"ubus":{"luci.netryx":["handoff"],"session":["list"]}}}}\n' >"$work/tree4f/usr/share/rpcd/acl.d/luci-app-netryx.json"
	red   "package-sane, LuCI ACL grants more than the handoff" sh scripts/package-sane.sh "$work/tree4f" "$real_pkg"
	cp -R "$real_tree" "$work/tree4g"
	rm -f "$work/tree4g/usr/share/luci/menu.d/luci-app-netryx.json"
	red   "package-sane, no LuCI menu entry" sh scripts/package-sane.sh "$work/tree4g" "$real_pkg"
	cp -R "$real_tree" "$work/tree4h"
	chmod 0644 "$work/tree4h/usr/libexec/rpcd/luci.netryx"
	red   "package-sane, LuCI handoff plugin not executable" sh scripts/package-sane.sh "$work/tree4h" "$real_pkg"
	cp -R "$real_tree" "$work/tree5"
	# One byte of a vendor name changed: only the checksum can see it.
	oui=$work/tree5/usr/share/netryx/oui.pack
	size=$(wc -c <"$oui" | tr -d ' ')
	flip "$oui" $((size - 100))
	red   "package-sane, vendor list pack damaged" sh scripts/package-sane.sh "$work/tree5" "$real_pkg"
	cp "$real_tree/usr/share/netryx/ip2asn.pack" "$oui"
	red   "package-sane, address table where the vendor list belongs" sh scripts/package-sane.sh "$work/tree5" "$real_pkg"
	rm -f "$oui"
	red   "package-sane, no vendor list" sh scripts/package-sane.sh "$work/tree5" "$real_pkg"
	cp -R "$real_tree" "$work/tree6"
	rm -f "$work/tree6/usr/share/netryx/appmap.tsv"
	red   "package-sane, no app map" sh scripts/package-sane.sh "$work/tree6" "$real_pkg"
	cp -R "$real_tree" "$work/tree7"
	geo=$work/tree7/usr/share/netryx/ip2asn.pack
	head -c 1000000 "$real_tree/usr/share/netryx/ip2asn.pack" >"$geo"
	red   "package-sane, address table pack cut short" sh scripts/package-sane.sh "$work/tree7" "$real_pkg"
	cp "$real_tree/usr/share/netryx/ip2asn.pack" "$geo"
	flip "$geo" 5000
	red   "package-sane, address table pack damaged" sh scripts/package-sane.sh "$work/tree7" "$real_pkg"
	rm -f "$geo"
	red   "package-sane, no address table" sh scripts/package-sane.sh "$work/tree7" "$real_pkg"
	cp -R "$real_tree" "$work/tree8"
	sed -i.bak '/Permission is hereby granted/d' "$work/tree8/usr/share/netryx/NOTICE"
	rm -f "$work/tree8/usr/share/netryx/NOTICE.bak"
	red   "package-sane, app map without its licence" sh scripts/package-sane.sh "$work/tree8" "$real_pkg"
	for plant in 's/The Go Authors/nobody/' 's/Jason Miller/nobody/' 's|golang.org/x/net|x|' 's/[Pp]react/x/g'; do
		sed "$plant" "$real_tree/usr/share/netryx/NOTICE" >"$work/tree8/usr/share/netryx/NOTICE"
		red   "package-sane, a library in the binary without its licence ($plant)" sh scripts/package-sane.sh "$work/tree8" "$real_pkg"
	done
	cp -R "$real_tree" "$work/tree9"
	chmod 0775 "$work/tree9/usr/sbin/netryx"
	red   "package-sane, group-writable binary" sh scripts/package-sane.sh "$work/tree9" "$real_pkg"
	chmod 0755 "$work/tree9/usr/sbin/netryx"
	chmod 0775 "$work/tree9/usr/share/netryx"
	red   "package-sane, group-writable directory" sh scripts/package-sane.sh "$work/tree9" "$real_pkg"
	chmod 0755 "$work/tree9/usr/share/netryx"
	chmod 0700 "$work/tree9/usr/sbin/netryx"
	red   "package-sane, binary not 0755" sh scripts/package-sane.sh "$work/tree9" "$real_pkg"
	cp -R package/netryx "$work/pkgs"
	sed '/nft delete table inet netryx_rules/d' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	red   "package-sane, apk removal leaves the rules table" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	cp package/netryx/mkapk.sh "$work/pkgs/mkapk.sh"
	sed '/nft delete table inet netryx_rules/d' package/netryx/mkipk.sh >"$work/pkgs/mkipk.sh"
	red   "package-sane, opkg removal leaves the rules table" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	sed 's|^/etc/init.d/netryx enable$|/etc/init.d/netryx enable; nft delete table inet netryx_rules|' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	cp package/netryx/mkipk.sh "$work/pkgs/mkipk.sh"
	red   "package-sane, an upgrade deletes the rules table" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	sed 's|^uci -q revert dhcp.netryx_safe$|uci -q revert dhcp.netryx_safe; uci -q commit dhcp|' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	red   "package-sane, removal commits everybody's dhcp changes" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	sed 's|^	awk "/^config.*|	cp /etc/config/dhcp "$t" \&\&|' package/netryx/mkipk.sh >"$work/pkgs/mkipk.sh"
	red   "package-sane, removal leaves a committed safe section" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	cp package/netryx/mkipk.sh "$work/pkgs/mkipk.sh"
	sed 's|^if grep -q "netryx_safe" /etc/config/dhcp 2>/dev/null \&\& t=.*|t=/tmp/netryx.dhcp; if grep -q netryx_safe /etc/config/dhcp; then|' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	red   "package-sane, removal writes a fixed path under /tmp" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	sed '/^cat > "$WORK\/post-deinstall"/,/^POSTDEL$/{/fw4 -q reload/d;}' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	cp package/netryx/mkipk.sh "$work/pkgs/mkipk.sh"
	red   "package-sane, apk removal leaves fw4's accept" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	cp package/netryx/mkapk.sh "$work/pkgs/mkapk.sh"
	sed '/^cat > "$CTRL\/postrm"/,/^POSTRM$/{/fw4 -q reload/d;}' package/netryx/mkipk.sh >"$work/pkgs/mkipk.sh"
	red   "package-sane, opkg removal leaves fw4's accept" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	cp package/netryx/mkipk.sh "$work/pkgs/mkipk.sh"
	cp -R "$real_tree" "$work/tree4"
	rm -f "$work/tree4/usr/share/nftables.d/chain-pre/input/netryx.nft"
	red   "package-sane, no fw4 include for the safe resolver" sh scripts/package-sane.sh "$work/tree4" "$real_pkg"
	sed 's/ kmod-nft-bridge//' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	red   "package-sane, no kmod-nft-bridge for isolation" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	sed '/nft delete table bridge netryx_iso/d' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	red   "package-sane, removal leaves the isolation table" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	sed 's|^/etc/init.d/netryx enable$|/etc/init.d/netryx enable; nft delete table bridge netryx_iso|' package/netryx/mkapk.sh >"$work/pkgs/mkapk.sh"
	red   "package-sane, an upgrade deletes the isolation table" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	cp package/netryx/mkapk.sh "$work/pkgs/mkapk.sh"
	green "package-sane, scripts copy restored" env NETRYX_PKG_SCRIPTS="$work/pkgs" sh scripts/package-sane.sh "$real_tree" "$real_pkg"
	red   "package-sane, subject missing" sh scripts/package-sane.sh "$work/nothing" "$real_pkg"
else
	echo "SKIPPED: package-sane has nothing built to check (run package/netryx/build.sh first)"
	fails=$((fails + 1))
fi

# ---- gate: the page stays small on the air ----------------------------------
# The first screen's bundle, each chunk loaded on demand and all of them
# together each have a gzip budget; planted faults go into copies.
if [ -s internal/web/dist/app.js ]; then
	green "bundle-budget, real build" sh scripts/bundle-budget.sh internal/web/dist
	mkdir -p "$work/bb/chunks"
	head -c 200000 /dev/urandom >"$work/bb/app.js"
	red   "bundle-budget, a first bundle over 60 KB" sh scripts/bundle-budget.sh "$work/bb"
	printf 'x' >"$work/bb/app.js"
	head -c 30000 /dev/urandom >"$work/bb/chunks/big.js"
	red   "bundle-budget, a chunk over its budget" sh scripts/bundle-budget.sh "$work/bb"
	rm "$work/bb/chunks/big.js"
	for i in 1 2 3 4 5 6 7 8; do head -c 22000 /dev/urandom >"$work/bb/chunks/c$i.js"; done
	red   "bundle-budget, chunks over the total" sh scripts/bundle-budget.sh "$work/bb"
	rm -r "$work/bb/chunks"; mkdir "$work/bb/chunks"
	green "bundle-budget, a small page" sh scripts/bundle-budget.sh "$work/bb"
	# Chunks each within their budget, but all imported by the first screen.
	for i in 1 2 3 4; do head -c 20000 /dev/urandom >"$work/bb/chunks/s$i.js"; done
	printf 'import"./chunks/s1.js";import{a}from"./chunks/s2.js";' >"$work/bb/app.js"
	printf 'import"./s3.js";import{b as c}from"./s4.js";' >>"$work/bb/chunks/s2.js"
	red   "bundle-budget, a first screen over 60 KB through its static imports" sh scripts/bundle-budget.sh "$work/bb"
	printf 'import("./chunks/s1.js");import("./chunks/s2.js");' >"$work/bb/app.js"
	green "bundle-budget, the same chunks loaded on demand" sh scripts/bundle-budget.sh "$work/bb"
	printf 'import"./chunks/gone.js";' >"$work/bb/app.js"
	red   "bundle-budget, a static import of a chunk that is not there" sh scripts/bundle-budget.sh "$work/bb"
	rm -r "$work/bb/chunks"; mkdir "$work/bb/chunks"; printf 'x' >"$work/bb/app.js"
	rm "$work/bb/app.js"
	red   "bundle-budget, bundle missing" sh scripts/bundle-budget.sh "$work/bb"
	# The login form's files: every static import of the page's script is
	# opened without a session, and nothing else is.
	green "login-assets, real build" sh scripts/login-assets.sh internal/web/dist
	rm -rf "$work/la"; cp -R internal/web/dist "$work/la"
	if [ -s "$work/la/first-screen.txt" ]; then
		sed '1d' internal/web/dist/first-screen.txt >"$work/la/first-screen.txt"
		red   "login-assets, a static import not opened" sh scripts/login-assets.sh "$work/la"
	else
		printf 'import"./chunks/la.js";' >>"$work/la/app.js"; printf 'x' >"$work/la/chunks/la.js"
		red   "login-assets, a static import not opened" sh scripts/login-assets.sh "$work/la"
	fi
	cp internal/web/dist/first-screen.txt "$work/la/first-screen.txt"
	echo "chunks/chunk-OTHER.js" >>"$work/la/first-screen.txt"
	red   "login-assets, a chunk opened that is not imported" sh scripts/login-assets.sh "$work/la"
	rm "$work/la/app.js"
	red   "login-assets, nothing to measure" sh scripts/login-assets.sh "$work/la"
else
	echo "SKIPPED: bundle-budget has no build to check (run web/build.sh first)"
	fails=$((fails + 1))
fi

# ---- gate: the console fetches nothing from outside the router ---------------
# Checked against the real build (web/build.sh), so the green case proves the
# namespace names Preact carries are not a false alarm; faults go into copies.
if [ -s internal/web/dist/app.js ]; then
	green "ui-offline, real build" sh scripts/ui-offline.sh internal/web/dist web/src
	cp -R internal/web/dist "$work/dist"
	cp -R web/src "$work/src"
	printf '\nfetch("https://x");\n' >>"$work/dist/app.js"
	red   "ui-offline, an outside address in the bundle" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	cp internal/web/dist/app.js "$work/dist/app.js"
	printf '<link rel="stylesheet" href="http://cdn.example/x.css">\n' >>"$work/dist/index.html"
	red   "ui-offline, an outside address in the page" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	cp internal/web/dist/index.html "$work/dist/index.html"
	printf '<script src="//cdn.example/x.js"></script>\n' >>"$work/dist/index.html"
	red   "ui-offline, a scheme-less address in the page" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	cp internal/web/dist/index.html "$work/dist/index.html"
	printf '\nnew WebSocket("wss://x.example/s");\n' >>"$work/dist/app.js"
	red   "ui-offline, a wss:// address in the bundle" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	cp internal/web/dist/app.js "$work/dist/app.js"
	printf '\nnew WebSocket("ws://x.example/s");\n' >>"$work/dist/app.js"
	red   "ui-offline, a ws:// address in the bundle" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	cp internal/web/dist/app.js "$work/dist/app.js"
	printf '\nexport function bad(e: HTMLElement, s: string) { e.innerHTML = s; }\n' >>"$work/src/main.tsx"
	red   "ui-offline, innerHTML in the sources" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	cp web/src/main.tsx "$work/src/main.tsx"
	green "ui-offline, copies restored" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	rm "$work/dist/app.js"
	red   "ui-offline, bundle missing" sh scripts/ui-offline.sh "$work/dist" "$work/src"
	red   "ui-offline, sources missing" sh scripts/ui-offline.sh internal/web/dist "$work/nosrc"
else
	echo "SKIPPED: ui-offline has no build to check (run web/build.sh first)"
	fails=$((fails + 1))
fi

# ---- gate: the history store fits its memory budget --------------------------
# The heavy profile is run for real: a budget too small for any store must go
# red, and a copy of the script with no tree to measure must not say OK.
green "memory-budget, real tree" sh scripts/memory-budget.sh
red   "memory-budget, a budget of 1 MB" env NETRYX_HEAP_BUDGET_MB=1 sh scripts/memory-budget.sh
mkdir -p "$work/nomem/scripts"
cp scripts/memory-budget.sh "$work/nomem/scripts/"
red   "memory-budget, nothing to measure" sh "$work/nomem/scripts/memory-budget.sh"

# ---- gate: the daily file fits its flash and memory budgets ------------------
# The daily profile is run for real: a file budget too small for any day must
# go red, and a copy of the script with no tree to measure must not say OK.
green "flash-budget, real tree" sh scripts/flash-budget.sh
red   "flash-budget, a file budget of 1 KB" env NETRYX_DAILY_BUDGET_KB=1 sh scripts/flash-budget.sh
red   "flash-budget, a heap budget of 1 KB" env NETRYX_DAILY_HEAP_BUDGET_KB=1 sh scripts/flash-budget.sh
mkdir -p "$work/noflash/scripts"
cp scripts/flash-budget.sh "$work/noflash/scripts/"
red   "flash-budget, nothing to measure" sh "$work/noflash/scripts/flash-budget.sh"

# ---- gate: the interventions journal fits the flash --------------------------
green "journal-budget, real tree" sh scripts/journal-budget.sh
red   "journal-budget, a budget of 1 KB" env NETRYX_JOURNAL_BUDGET_KB=1 sh scripts/journal-budget.sh
# Just under what the measured cost gives (500.7 KB a day): the model
# must count 10 KiB an append, not the 4 KiB page it once assumed.
red   "journal-budget, a budget just under the measured cost" env NETRYX_JOURNAL_BUDGET_KB=480 sh scripts/journal-budget.sh
mkdir -p "$work/nojournal/scripts"
cp scripts/journal-budget.sh "$work/nojournal/scripts/"
red   "journal-budget, nothing to measure" sh "$work/nojournal/scripts/journal-budget.sh"

# ---- gate: everything a person reads is English ------------------------------
# Faults go into copies of the real sources; a test file's Cyrillic is data and
# must not trip it.
green "english-only, real tree" sh scripts/english-only.sh
mkdir -p "$work/eng"
cp -R web/src "$work/eng/src"
cp -R internal/alerts "$work/eng/alerts"
green "english-only, copies"     sh scripts/english-only.sh "$work/eng/src" "$work/eng/alerts"
printf '\nexport const NOTE = "\320\235\320\276\320\262\320\270\320\271";\n' >>"$work/eng/src/ui.tsx"
red   "english-only, Cyrillic on the page" sh scripts/english-only.sh "$work/eng/src" "$work/eng/alerts"
cp web/src/ui.tsx "$work/eng/src/ui.tsx"
printf '\nconst alertText = "\320\242\321\200\320\270\320\262\320\276\320\263\320\260"\n' >>"$work/eng/alerts/telegram.go"
red   "english-only, Cyrillic in a Telegram alert" sh scripts/english-only.sh "$work/eng/src" "$work/eng/alerts"
cp internal/alerts/telegram.go "$work/eng/alerts/telegram.go"
printf '\nconst device = "\320\232\320\260\320\274\320\265\321\200\320\260"\n' >>"$work/eng/alerts/telegram_test.go"
green "english-only, a Cyrillic device name in a test" sh scripts/english-only.sh "$work/eng/src" "$work/eng/alerts"
mkdir -p "$work/eng/house"
cp test/house/house.sh "$work/eng/house/house.sh"
green "english-only, the house test script" sh scripts/english-only.sh "$work/eng/house"
printf '\nlog "\320\277\320\265\321\200\320\265\320\262\321\226\321\200\320\272\320\260"\n' >>"$work/eng/house/house.sh"
red   "english-only, Cyrillic in a test script's output" sh scripts/english-only.sh "$work/eng/house"
red   "english-only, subject missing" sh scripts/english-only.sh "$work/eng/none"

# ---- gate: CLAUDE.md is an index of docs/promises -----------------------------
# Each fault is planted in a copy. redfor also reads the reason, so a gate that
# goes red for something else does not count as having caught the fault.
redfor() { # redfor <name> <text the output must hold>
	if sh scripts/promises-are-indexed.sh "$work/idx" >"$work/out" 2>&1; then
		echo "TOOTHLESS: $1 stayed green on a planted fault"; fails=$((fails + 1))
	elif ! grep -qF -- "$2" "$work/out"; then
		echo "WRONG REASON: $1:"; sed 's/^/    /' "$work/out"; fails=$((fails + 1))
	else
		echo "ok (red on fault): $1"
	fi
	idxcopy
}
idxcopy() {
	rm -rf "$work/idx"; mkdir -p "$work/idx/docs"
	cp CLAUDE.md "$work/idx/"; cp -R docs/promises "$work/idx/docs/"
}
green "promises-are-indexed, real tree" sh scripts/promises-are-indexed.sh
idxcopy
printf '%s\n' '- **A promise nobody listed.** (not enforced)' >>"$work/idx/docs/promises/dns.md"
redfor "promises-are-indexed, an invariant CLAUDE.md does not list" "does not list: A promise nobody listed."
printf '# The promise about nothing\n\n- **Nothing holds.**\n' >"$work/idx/docs/promises/nothing.md"
redfor "promises-are-indexed, a file CLAUDE.md does not name" "docs/promises/nothing.md is not listed"
rm "$work/idx/docs/promises/dns.md"
redfor "promises-are-indexed, a listed file that is gone" "docs/promises/dns.md, which does not exist"
sed -i.sedbak 's/^# The promise about DNS$/# The promise about names/' "$work/idx/docs/promises/dns.md"
redfor "promises-are-indexed, a heading that differs" 'is headed "The promise about names"'
sed -i.sedbak 's/^- Forced DNS sends/- Forced DNS may send/' "$work/idx/CLAUDE.md"
redfor "promises-are-indexed, opening words that differ" "does not hold: Forced DNS may send"
awk 'BEGIN { for (i = 0; i < 3400; i++) printf "a long rule " }' >>"$work/idx/CLAUDE.md"
redfor "promises-are-indexed, CLAUDE.md over its ceiling" "over its ceiling"
sed -i.sedbak 's/^## The promises$/## The rules/' "$work/idx/CLAUDE.md"
redfor "promises-are-indexed, the list is gone" "measured nothing"
sed -i.sedbak 's/^- Forced DNS sends/- Forced DNS always sends/' "$work/idx/CLAUDE.md"
sed -i.sedbak 's/^- \*\*Forced DNS sends/- **Forced DNS always sends/' "$work/idx/docs/promises/dns.md"
green "promises-are-indexed, opening words changed in both" sh scripts/promises-are-indexed.sh "$work/idx"

# ---- gate: the console's own TLS is 1.3 only ----------------------------------
# The planted fault is the old setting, TLS 1.2 as the floor: the test that a
# 1.2-only client is refused must go red on it, and stay green on the real tree.
green "tls13-only, real tree" go test -count=1 -run 'TestTheConsoleRefusesATLS12Client|TestTheConsoleNegotiatesTLS13WithTheHybridKeyExchange' ./cmd/netryx
cp cmd/netryx/console.go "$work/console.go.bak"
sed -i.sedbak 's/MinVersion: tls.VersionTLS13}/MinVersion: tls.VersionTLS12}/' cmd/netryx/console.go && rm -f cmd/netryx/console.go.sedbak
cmp -s cmd/netryx/console.go "$work/console.go.bak" && { echo "TOOTHLESS: the planted TLS 1.2 floor was not planted"; fails=$((fails + 1)); }
red "tls13-only, a TLS 1.2 floor" go test -count=1 -run 'TestTheConsoleRefusesATLS12Client' ./cmd/netryx
cp "$work/console.go.bak" cmd/netryx/console.go

# ---- gate: every entry of a package is root's ----------------------------------
printf 'info:\n  name: netryx\npaths: # 1 items\n  - acl:\n      mode: 0755\n      user: root\n      group: root\n    files: # 1 items\n      - name: netryx\n        acl:\n          mode: 0755\n          user: root\n          group: root\n' >"$work/owners.txt"
green "apk-owners, root's package" sh scripts/apk-owners.sh "$work/owners.txt"
sed '$s/root/nobody/' "$work/owners.txt" >"$work/owners-bad.txt"
red   "apk-owners, a file of group nobody" sh scripts/apk-owners.sh "$work/owners-bad.txt"
sed 's/user: root/user: nobody/' "$work/owners.txt" >"$work/owners-bad.txt"
red   "apk-owners, built by a user alpine does not know" sh scripts/apk-owners.sh "$work/owners-bad.txt"
printf 'info:\n  name: netryx\n' >"$work/owners-bad.txt"
red   "apk-owners, no entry measured" sh scripts/apk-owners.sh "$work/owners-bad.txt"

# ---- gate: the feed holds what a feed is made of -------------------------------
# A feed of the right shape with dummy bytes and a throwaway key is all
# gate-feed-tree.sh reads. The signatures are gate-feed.sh's, whose teeth run
# where the feed is signed (scripts/teeth-feed.sh). Each case gets a new copy.
throwaway() { openssl ecparam -name prime256v1 -genkey -noout 2>/dev/null; }
throwaway | openssl ec -pubout -out "$work/feedkey.pem" 2>/dev/null
nfeed=0
fakefeed() {
	nfeed=$((nfeed + 1)); feed=$work/feed$nfeed; mkdir -p "$feed"
	touch "$feed/.nojekyll"; echo page >"$feed/index.html"; cp "$work/feedkey.pem" "$feed/netryx.pem"
	for a in $(sed -n 's/.* apk: \([a-z0-9_-]*\) }.*/\1/p' .github/workflows/ci.yml); do
		mkdir -p "$feed/25.12/$a"
		echo index >"$feed/25.12/$a/packages.adb"; echo pkg >"$feed/25.12/$a/netryx-0.1.0-r1.apk"
	done
}
feedred() { # feedred <name> <text the output must hold>
	if FEED="$feed" PUB_KEY="$work/feedkey.pem" sh scripts/gate-feed-tree.sh >"$work/out" 2>&1; then
		echo "TOOTHLESS: feed tree, $1 stayed green on a planted fault"; fails=$((fails + 1))
	elif ! grep -qF -- "$2" "$work/out"; then
		echo "WRONG REASON: feed tree, $1:"; sed 's/^/    /' "$work/out"; fails=$((fails + 1))
	else
		echo "ok (red on fault): feed tree, $1"
	fi
	fakefeed
}
fakefeed
green "feed tree, a feed" env FEED="$feed" PUB_KEY="$work/feedkey.pem" sh scripts/gate-feed-tree.sh
touch "$feed/25.12/x86_64/.DS_Store"
feedred "a .DS_Store" "FAIL check_only_feed_files: a .DS_Store"
echo notes >"$feed/notes.txt"
feedred "a stray file" "FAIL check_only_feed_files: files a feed does not carry"
ln -s ../../index.html "$feed/25.12/x86_64/netryx-0.1.0-r2.apk"
feedred "a symbolic link" "FAIL check_only_feed_files: symbolic links"
mv "$feed/.nojekyll" "$work/nojekyll"
feedred "no .nojekyll" "FAIL check_nojekyll"
throwaway | openssl ec -pubout -out "$feed/netryx.pem" 2>/dev/null
feedred "another key published" "FAIL check_published_key: the feed's netryx.pem is not"
mv "$feed/25.12/x86_64" "$work/x86_64"
feedred "an architecture missing" "FAIL check_architectures: architectures"
echo pkg >"$feed/25.12/x86_64/netryx-0.1.0-r2.apk"
feedred "two packages in one architecture" "FAIL check_architectures: x86_64 holds"
throwaway >>"$feed/index.html"
feedred "a private key in the feed" "FAIL check_no_private_key"
feed=$work/no-such-feed
feedred "no feed at all" "measured nothing"

[ "$fails" -eq 0 ] || { echo "$fails gate(s) without teeth"; exit 1; }
echo "every gate went red on its own fault and stayed green on a good tree"

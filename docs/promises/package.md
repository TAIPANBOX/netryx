# The promise about the package

- **A package is a package**: the tree carries the service, its config, the
  binary and the three data files the config names, each what it claims to be
  (`oui.pack` and `ip2asn.pack` each passing `tools/datapack -verify` of its
  own kind, a non-empty `appmap.tsv` with the v2fly MIT licence text in
  `NOTICE`); every mode
  is set by `build.sh` (binary and init script 0755, nothing group- or
  world-writable); and the file is not smaller than a quarter of the binary.
  (gate: `scripts/package-sane.sh`)
- **The binary matches the architecture the package claims.** (gate: `scripts/elf-arch.sh`)
- **Every file and directory of the package belongs to root**, whoever built it:
  `mkapk.sh` packs a copy given to root inside the container and reads the
  package back. (gate: `scripts/apk-owners.sh`, run by `mkapk.sh`, with its
  cases in `scripts/gates-have-teeth.sh`)
- **The feed holds only what a feed is made of, under the key in `keys/`**: per
  architecture one index and one package, no stray file, no private key.
  (gate: `scripts/gate-feed-tree.sh`, with its cases in
  `scripts/gates-have-teeth.sh`; signatures: `scripts/gate-feed.sh` and
  `scripts/teeth-feed.sh`, run by `scripts/publish-feed.sh`)
- **History survives a sysupgrade**: the package lists `/etc/netryx/` in
  `/lib/upgrade/keep.d/netryx`. (gate: `scripts/package-sane.sh`)
- **Removing the package removes the rules table, an upgrade never does**:
  apk's pre-deinstall and opkg's prerm delete `inet netryx_rules`; the
  scripts that also run on upgrade do not name it. (gate: `scripts/package-sane.sh`)
- **Removal takes the safe resolver's section away and commits nobody's
  dhcp changes**: it reverts its own changes and cuts a committed copy out of
  `/etc/config/dhcp` through a `mktemp` file beside it and one `mv`, never
  `uci commit` and never a fixed name under /tmp. (gate: `scripts/package-sane.sh`,
  which runs both removal scripts against a copy)
- **Isolation's bridge table has its module and goes with the package**: both
  packages depend on `kmod-nft-bridge`, removal deletes `bridge netryx_iso`,
  and the scripts that also run on upgrade do not name it.
  (gate: `scripts/package-sane.sh`)
- **A filtered device in a zone whose input is REJECT still reaches the safe
  resolver**: the package ships the fw4 include
  `/usr/share/nftables.d/chain-pre/input/netryx.nft`, accepting exactly DNS
  redirected to 553 (`ct status dnat`), and the install reloads fw4; the
  removal reloads it again once the files are gone, so the accept goes with
  the package. (gate: `scripts/package-sane.sh`, with its cases in
  `scripts/gates-have-teeth.sh`; measured docs/stage2b-measured.md section 7;
  the line left behind found on beryl1, docs/small-router-memory-measured.md)
- **The first screen stays small, whatever is added**: the page is split into
  chunks by esbuild, every screen past the overview and the clients list
  loaded when it is first opened (`web/src/lazy.tsx`); the first screen
  (`app.js` and every chunk it imports statically, transitively) is held to
  60 KB gzipped, each chunk to 24 KB and all files together to 160 KB. A chunk
  that cannot be loaded (an upgrade under an open page) says so and offers a
  reload. (gate: `scripts/bundle-budget.sh`, run by `web/build.sh`, with its
  cases in `scripts/gates-have-teeth.sh`)
- **A package never ships the "not built" page by accident.** `build.sh`
  builds the page first where node is installed and refuses to package
  without `internal/web/dist/index.html` unless `NETRYX_ALLOW_NO_UI=1`.
  (not enforced by a gate: proven by hand, see the Task 9 report)
- **The data files' licences travel with them**: `build.sh` writes
  `/usr/share/netryx/NOTICE` beside them and refuses to ship `appmap.tsv`
  without the v2fly MIT licence text. The code compiled into the binary (Go,
  golang.org/x, preact) has its licence there too, and a library of `go.mod` or
  `web/package.json` that NOTICE does not name stops the package.
  (gate: `scripts/package-sane.sh`, with its cases in `scripts/gates-have-teeth.sh`)
- **An upgrade restarts what it upgrades.** apk runs `post-upgrade`, not
  `post-install`, when replacing a package. (not enforced: proven by hand on
  the Brume 2026-09-15, pid 9853 -> 9985)
- **Build output never enters the repository.** (not enforced: `.gitignore`
  only, and fourteen files had already been committed before it existed)

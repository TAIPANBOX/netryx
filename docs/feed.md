# The signed feed

netryx installs from its own apk feed, <https://taipanbox.github.io/netryx/>. The router trusts the
feed's key once, and apk then checks every package and index against it.

## How a release is published

```sh
FROM_CI=<ci.yml run on main> ./scripts/publish-feed.sh
```

1. **Take the packages from CI.** The run must be `ci.yml`, a push to `main`, green, and for the
   commit checked out here; each package names the git tree it was built from, and that has to be
   the tree here too.
2. **Sign them on one workstation**, in the pinned alpine image with no network. The private key is in
   that machine's keychain, whose owner approves every read, and is never a CI secret: a router that
   trusts this key keeps trusting it until a person deletes the file, so it cannot be revoked.
3. **Check the result**: `scripts/gate-feed.sh` (signatures, architecture, root ownership, the index),
   and `scripts/teeth-feed.sh`, which requires that gate to fail on twelve damaged feeds.
4. **Publish** one commit on `gh-pages`, then wait until GitHub Pages serves the key and every index
   byte for byte as signed.

`scripts/vlab-feed.sh` installs from the signed feed on an OpenWrt router in the virtual lab before
it is published: refused without the key, with another key and with a damaged package; installed with
the right one, every file root's, `netryx check` all in place.

The key's SHA-256: `7ecf4dcfa7d498b3ee5c5a23235c6829c6b0a2beee039b835978eea832c5fdd6`.

# feed-common.sh -- what the feed scripts share. Sourced, never run; ROOT is set by the caller.
#
# The feed is signed and checked by apk-tools v3, which exists here only in the alpine image
# package/netryx/mkapk.sh pins. That image runs on this Mac's own Docker, so the signing key never
# leaves the machine that holds it. --pull never makes sure nothing is fetched for it.

REPO=${REPO:-TAIPANBOX/netryx}
RELEASE=${RELEASE:-25.12}
BASE_URL=${BASE_URL:-https://taipanbox.github.io/netryx}
ALPINE=${ALPINE:-$(sed -n 's/^ALPINE=\${ALPINE:-\(.*\)}$/\1/p' "$ROOT/package/netryx/mkapk.sh")}
# The architectures CI builds, read from its matrix so the feed cannot drift from it.
ARCHES=${ARCHES:-$(sed -n 's/.* apk: \([a-z0-9_-]*\) }.*/\1/p' "$ROOT/.github/workflows/ci.yml" | LC_ALL=C sort | tr '\n' ' ')}

# The private key: one generic password in the login keychain, the PEM in base64 (feed-keygen.sh).
FEED_KEY_SERVICE=netryx-feed-signing-key
FEED_KEY_ACCOUNT=TAIPANBOX/netryx
FEED_KEYCHAIN=${FEED_KEYCHAIN:-$HOME/Library/Keychains/login.keychain-db}

# feed_key_present: the keychain item exists. Reads its attributes only, never the secret.
feed_key_present() {
	security find-generic-password -s "$FEED_KEY_SERVICE" -a "$FEED_KEY_ACCOUNT" "$FEED_KEYCHAIN" >/dev/null 2>&1
}

# feed_private_key: the PEM on standard output, for a pipe and nothing else.
feed_private_key() {
	security find-generic-password -s "$FEED_KEY_SERVICE" -a "$FEED_KEY_ACCOUNT" -w "$FEED_KEYCHAIN" | base64 -D
}

# The container's options on either machine: no network, its work space /w in memory.
FEED_DOCKER_OPTS="--rm -i --pull never --network none --tmpfs /w:rw,size=1200m,mode=0700"

# in_pinned_alpine <script>: runs a script of this machine in the pinned alpine image, standard
# input and output passed through. Whatever it reads, the signing key included, comes on standard
# input and is never written to disk or put on a command line; the container is gone when the
# script ends.
in_pinned_alpine() {
	docker ps >/dev/null 2>&1 || {
		echo "feed: Docker on this Mac does not answer (docker ps); start Docker Desktop" >&2
		return 1
	}
	docker image inspect "$ALPINE" >/dev/null 2>&1 || {
		echo "feed: this Mac's Docker has no $ALPINE; fetch it once with: docker pull $ALPINE" >&2
		return 1
	}
	# shellcheck disable=SC2086 # the options, split on purpose
	docker run $FEED_DOCKER_OPTS "$ALPINE" sh -c "$(cat "$1")"
}

# feed_tar <dir> <path...>: a tar of paths under dir on standard output, with no macOS metadata.
feed_tar() {
	d=$1
	shift
	COPYFILE_DISABLE=1 tar --no-xattrs --no-mac-metadata -C "$d" -cf - "$@"
}

# git_at <dir> <arguments...>: git in that tree and no other. git runs a hook with these variables set
# to the repository being pushed, and -C alone does not clear them.
git_at() {
	env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE git -C "$@"
}

# require_main_tree: the working tree is clean and HEAD is origin/main, so what is signed and
# published comes from main's own history. FEED_TRIAL=1 lifts the second half for a trial build of
# a pull request, which is never published: publish-feed.sh builds again without it.
require_main_tree() {
	dirty=$(git_at "$ROOT" status --porcelain)
	[ -z "$dirty" ] || {
		echo "$1: the working tree is not clean; commit first:" >&2
		echo "$dirty" >&2
		exit 1
	}
	git_at "$ROOT" fetch -q origin main
	head=$(git_at "$ROOT" rev-parse HEAD)
	main=$(git_at "$ROOT" rev-parse origin/main)
	if [ "$head" != "$main" ]; then
		if [ "${FEED_TRIAL:-0}" = 1 ]; then
			echo "==> trial: HEAD $head is not origin/main $main; this build is never published"
		else
			echo "$1: HEAD ($head) is not origin/main ($main); refusing" >&2
			exit 1
		fi
	fi
}

# pages_source: what the Pages site serves, as "<branch> <path>", or "none" when there is no site.
# gh prints an HTTP error's body on standard output and "gh: <message> (HTTP <code>)" on standard
# error; only a 404 means no site, and any other failure stops here.
pages_source() {
	err=$(mktemp)
	if out=$(gh api "repos/$REPO/pages" --jq '"\(.source.branch) \(.source.path)"' 2>"$err"); then
		rm -f "$err"
		echo "$out"
	elif grep -q '(HTTP 404)' "$err"; then
		rm -f "$err"
		echo none
	else
		echo "publish-feed.sh: reading the Pages site failed:" >&2
		cat "$err" >&2
		rm -f "$err"
		return 1
	fi
}

# pages_on_gh_pages: GitHub Pages serves the gh-pages branch from its root, read back from GitHub.
#
# The first push to gh-pages can turn Pages on by itself. Then, for a while, reading the site says
# 404 because it is still being created, and turning it on says 409 because it is already on. So a
# 409 counts as on, and whatever was done, the source is read again until it says gh-pages /. This
# ends at PAGES_TRIES reads, PAGES_SLEEP seconds apart.
pages_on_gh_pages() {
	tries=0
	while :; do
		src=$(pages_source) || return 1
		case "$src" in
		"gh-pages /")
			echo "Pages serves gh-pages /"
			return 0
			;;
		none)
			out=$(gh api -X POST "repos/$REPO/pages" -f 'source[branch]=gh-pages' -f 'source[path]=/' 2>&1) && rc=0 || rc=$?
			if [ "$rc" = 0 ]; then
				echo "Pages turned on for gh-pages /"
			elif printf '%s\n' "$out" | grep -q '(HTTP 409)'; then
				echo "Pages is already on (HTTP 409), turned on by the push; reading it again"
			else
				printf 'publish-feed.sh: turning Pages on failed:\n%s\n' "$out" >&2
				return 1
			fi
			;;
		*)
			gh api -X PUT "repos/$REPO/pages" -f 'source[branch]=gh-pages' -f 'source[path]=/' >/dev/null || return 1
			echo "Pages moved from '$src' to gh-pages /"
			;;
		esac
		tries=$((tries + 1))
		[ "$tries" -lt "${PAGES_TRIES:-20}" ] || {
			echo "publish-feed.sh: Pages does not serve gh-pages / after $tries reads (last: $src)" >&2
			return 1
		}
		sleep "${PAGES_SLEEP:-6}"
	done
}

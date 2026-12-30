#!/bin/sh
# Does every file and directory of a package belong to root?
#
#   scripts/apk-owners.sh <output of `apk adbdump package.apk`>
#
# An apk names the owner of every entry, and `apk mkpkg` has no option to set
# it: it takes the ids of the tree it reads and writes nobody for one it cannot
# name. Built on a CI runner (uid 1001), the package would have put
# /usr/sbin/netryx and /etc/init.d/netryx, both run as root, on the router as
# nobody's files.
set -eu
dump=${1:?usage: apk-owners.sh <adbdump.txt>}
count() { grep -cE "$1" "$dump" || true; }
entries=$(count '^[[:space:]]*(- )?acl:')
users=$(count '^[[:space:]]*user: root$')
groups=$(count '^[[:space:]]*group: root$')
[ "$entries" -gt 0 ] || { echo "measured nothing: $dump lists no entry" >&2; exit 1; }
if [ "$users" -ne "$entries" ] || [ "$groups" -ne "$entries" ]; then
	echo "$entries entries, $users owned by user root, $groups by group root; every entry must be root's:" >&2
	grep -E '^[[:space:]]*(user|group):' "$dump" | grep -v ': root$' | sort | uniq -c >&2
	exit 1
fi
echo "$entries entries, all root:root"

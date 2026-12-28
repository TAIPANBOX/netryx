#!/bin/sh
# CLAUDE.md lists every invariant by its opening words, the text of each lives
# in docs/promises/, and CLAUDE.md stays small enough to be read whole at the
# start of every session, which is when an agent reads it.
#
#   sh scripts/promises-are-indexed.sh [tree]
#
# Checked: every file in docs/promises/ is named under one heading of the
# "## The promises" section, the heading is the file's own, the bold opening
# words of its bullets are listed there in the same order, nothing is listed
# that has no file, and CLAUDE.md is at most LIMIT bytes. Not checked: whether
# a text is good, or whether anyone opened it.
set -eu
cd "${1:-$(dirname "$0")/..}"
python3 -c '
import re, sys
from pathlib import Path

LIMIT = 40000
fold = lambda s: " ".join(s.split())
problems = []

files = {}
for p in sorted(Path("docs/promises").glob("*.md")):
    text = p.read_text(encoding="utf-8")
    head = re.match(r"# (.+)\n", text)
    if not head:
        problems.append("%s does not open with its heading" % p)
        continue
    titles = []
    for item in re.split(r"(?m)^(?=- )", text)[1:]:
        m = re.match(r"- \*\*(.+?)\*\*", item, re.S)
        if m:
            titles.append(fold(m[1]))
        else:
            problems.append("%s: an invariant with no opening words in bold: %s" % (p, fold(item)[:70]))
    files[str(p)] = (head[1], titles)

claude = Path("CLAUDE.md").read_text(encoding="utf-8") if Path("CLAUDE.md").is_file() else ""
section = re.search(r"(?ms)^## The promises\n(.*?)(?=^## |\Z)", claude)
listed = {}
for part in re.split(r"(?m)^### ", section[1] if section else "")[1:]:
    head = part.split("\n", 1)[0]
    name = re.search(r"(?m)^`(docs/promises/[^`]+)`$", part)
    if not name:
        problems.append("CLAUDE.md names no file under \"%s\"" % head)
        continue
    if name[1] in listed:
        problems.append("CLAUDE.md names %s twice" % name[1])
    listed[name[1]] = (head, [fold(t) for t in re.findall(r"(?m)^- (.+)$", part)])

count = sum(len(t) for _, t in files.values())
if not count or not listed:
    print("measured nothing: %d invariant(s) in docs/promises/, %d promise(s) listed in CLAUDE.md" % (count, len(listed)))
    sys.exit(1)

for f in sorted(set(files) - set(listed)):
    problems.append("%s is not listed in CLAUDE.md" % f)
for f in sorted(set(listed) - set(files)):
    problems.append("CLAUDE.md lists %s, which does not exist" % f)
for f in sorted(set(files) & set(listed)):
    (h1, t1), (h2, t2) = files[f], listed[f]
    if h1 != h2:
        problems.append("%s is headed \"%s\" and CLAUDE.md calls it \"%s\"" % (f, h1, h2))
    for t in t1:
        if t not in t2:
            problems.append("%s holds an invariant CLAUDE.md does not list: %s" % (f, t))
    for t in t2:
        if t not in t1:
            problems.append("CLAUDE.md lists an invariant %s does not hold: %s" % (f, t))
    if sorted(t1) == sorted(t2) and t1 != t2:
        problems.append("%s and CLAUDE.md list the same invariants in another order" % f)
    if len(t2) != len(set(t2)):
        problems.append("CLAUDE.md lists an invariant of %s twice" % f)

size = len(claude.encode("utf-8"))
if size > LIMIT:
    problems.append("CLAUDE.md is %d bytes, %d over its ceiling of %d" % (size, size - LIMIT, LIMIT))
for p in problems:
    print(p)
if problems:
    print("promises-are-indexed: %d problem(s) between CLAUDE.md and docs/promises/" % len(problems))
    sys.exit(1)
print("promises-are-indexed: %d invariants in %d promises, each listed; CLAUDE.md is %d bytes, %d to spare" % (count, len(files), size, LIMIT - size))
'

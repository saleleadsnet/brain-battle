"""Fails if real competitive puzzles, answers, or private settings were ever
committed: in the current files or anywhere in this branch's history.

    python3 -I tools/check_no_private_content.py

This repository is public, so removing such a file later does not help:
its puzzles have to be thrown away. Only the public test pool is allowed."""
import json, re, subprocess, sys

ALLOWED_POOL = "firebase/functions/testdata/competitive_pool.test.json"
POOL_GENERATOR = "firebase/functions/testdata/make_test_pool.py"
FORBIDDEN_NAMES = re.compile(
    r"(^|/)(google-services\.json|GoogleService-Info\.plist|key\.properties|service-account[^/]*\.json"
    r"|[^/]*\.(jks|keystore|p12|pem))$|^firebase/functions/private/|^config/(?!example\.json$)[^/]*\.json$")
POOL = re.compile(rb'"pool"\s*:\s*"competitive"')
SECRETS = re.compile(rb"-----BEGIN [A-Z ]*PRIVATE KEY-----|\"private_key\"\s*:|AIza[0-9A-Za-z_-]{35}")


def git(*args, data=None):
    return subprocess.run(["git", *args], input=data, stdout=subprocess.PIPE, check=True).stdout


def check(name, blob):
    if FORBIDDEN_NAMES.search(name):
        yield "a file that must stay private"
    if SECRETS.search(blob):
        yield "looks like a key"
    if POOL.search(blob) and name != POOL_GENERATOR:
        if name != ALLOWED_POOL:
            yield "competitive puzzles"
        else:
            for p in json.loads(blob)["puzzles"]:
                if not p["id"].startswith("tst"):
                    yield f"{p['id']} is not a test puzzle"


# Every version of every file reachable from HEAD.
names = {}
for line in git("rev-list", "--objects", "HEAD").decode().splitlines():
    sha, _, name = line.partition(" ")
    if name:
        names[sha] = name
out = git("cat-file", "--batch", data="\n".join(names).encode() + b"\n")
seen, problems, at = 0, [], 0
for sha, name in names.items():
    end = out.index(b"\n", at)
    _, kind, size = out[at:end].split()
    blob = out[end + 1:end + 1 + int(size)]
    at = end + 2 + int(size)
    if kind != b"blob":
        continue
    seen += 1
    problems += [f"{name} ({sha[:9]}): {p}" for p in check(name, blob)]
if problems:
    print("FAIL\n  " + "\n  ".join(problems))
    sys.exit(1)
print(f"OK {seen} file versions, no private content")

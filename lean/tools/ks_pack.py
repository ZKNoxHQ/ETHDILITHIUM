#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""A standalone archive of the proof and of everything that its check reads.

Run from bench/key-specific in a git worktree:

    python3 formal/tools/ks_pack.py OUT.zip [--message FILE]

The archive holds one folder, named after the version of the proof, with

- bench/key-specific as committed at HEAD (`git ls-files`): the artifacts
  whose bytes the proofs are about, the generators and the deployment
  compilers that formal/ks_check.sh and the differential tests read, the KAT
  file, package.json and its lock;
- bench/key-specific/formal, VERSION.md and DECISIONS.md as they are in the
  worktree, committed or not, without build products (.lake, __pycache__,
  axioms.log);
- LICENSE of the repository;
- STANDALONE.md, written here: the commit, what is needed and the commands
  of the check;
- with --message, the file given (the commit message of the version).

The check then runs in the extracted folder without the rest of the
repository. The script refuses a worktree whose committed files of
bench/key-specific are modified outside the proof, so that the archive holds
the commit that STANDALONE.md names. Entries are sorted and carry the date of
that commit: the same worktree gives the same bytes.
"""
import argparse
import hashlib
import os
import re
import subprocess
import sys
import time
import zipfile
from pathlib import Path

KS = "bench/key-specific"
PROOF = (f"{KS}/formal/", f"{KS}/VERSION.md", f"{KS}/DECISIONS.md")
SKIP_DIRS = {".lake", "__pycache__"}
SKIP_FILES = {"axioms.log"}

STANDALONE = """# Lean proof of the key-specific ML-DSA-65 verifiers, formal {version}: standalone archive

This folder holds the proof and everything that its check reads from the repository ZKNoxHQ/ETHDILITHIUM,
branch `keyspecific2`.

- `bench/key-specific/`: the directory as committed at {head} ({n_up} files, unchanged).
- `bench/key-specific/formal/`, `bench/key-specific/VERSION.md` and `bench/key-specific/DECISIONS.md`: the proof,
  its changelog and its decision records ({n_proof} files).
- `LICENSE`: the license of the repository.

`bench/key-specific/formal/README.md` says what is proved, under which hypotheses, and what is left to tests.

## Check

Linux amd64 with elan, Python 3.12 and Node 22 or 24 with npm. The network is needed once: for the Lean toolchain
that `formal/lean-toolchain` pins, for the Python packages below and for the packages of `package-lock.json`.

```bash
cd bench/key-specific
python3 -m venv .venv
. .venv/bin/activate
python3 -m pip install eth-utils==6.0.0 'eth-hash[pycryptodome]==0.8.0' pyrevm==0.3.7
npm ci
bash formal/ks_check.sh
```

The script builds the library and the `kscheck` program, compares each generated file with the output of its
generator, rejects any axiom other than `propext`, `Quot.sound` and `Classical.choice`, and runs the differential
tests. It ends with status 0. The first build is long, and several modules need up to 4.5 GB of memory each:
`formal/README.md` lists them and says how to build them one at a time.

## In the repository

The proof goes into a worktree of the repository at this commit by copying `bench/key-specific/formal/`,
`bench/key-specific/VERSION.md` and `bench/key-specific/DECISIONS.md`. The other files of the archive are those of
the commit.
"""


def git(root, *args):
    done = subprocess.run(["git", "-C", str(root), *args], capture_output=True)
    if done.returncode:
        sys.exit(f"run from {KS} in a git worktree (git {args[0]}: {done.stderr.decode().strip()})")
    return done.stdout


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("out", help="the archive to write")
    ap.add_argument("--message", help="a commit message to put at the top of the folder")
    args = ap.parse_args()

    root = Path(git(".", "rev-parse", "--show-toplevel").decode().strip())
    if Path.cwd().resolve() != (root / KS).resolve():
        sys.exit(f"run from {KS}")
    head = git(root, "rev-parse", "HEAD").decode().strip()
    when = time.gmtime(int(git(root, "log", "-1", "--format=%ct").decode()))[:6]

    # the committed files of the directory must be the ones of HEAD
    dirty = []
    for entry in git(root, "status", "--porcelain=v1", "-z", "--", KS).decode().split("\0"):
        if entry and not entry.startswith("??") and not entry[3:].startswith(PROOF):
            dirty.append(entry)
    if dirty:
        sys.exit("committed files of the directory are modified:\n  " + "\n  ".join(dirty))

    upstream = [p for p in git(root, "ls-files", "-z", "--", KS).decode().split("\0")
                if p and not p.startswith(PROOF)]
    proof = [f"{KS}/VERSION.md", f"{KS}/DECISIONS.md"]
    for base, dirs, files in os.walk(root / KS / "formal"):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        rel = Path(base).relative_to(root).as_posix()
        proof += [f"{rel}/{name}" for name in files if name not in SKIP_FILES]
    for p in upstream + proof + ["LICENSE"]:
        if not (root / p).is_file():
            sys.exit(f"missing: {p}")

    readme = (root / KS / "formal/README.md").read_text()
    m = re.search(r"Formal (\d+\.\d+\.\d+) follows `keyspecific2` at ([0-9a-f]{7,40})", readme)
    if not m:
        sys.exit("formal/README.md does not name the version and the commit of the proof")
    version, followed = m[1], m[2]
    if not head.startswith(followed):
        print(f"warning: the proof follows {followed} and HEAD is {head[:7]}; run formal/ks_check.sh at this commit")
    top = f"ethdilithium-keyspecific2-lean-{version}"

    entries = {p: (root / p).read_bytes() for p in upstream + proof + ["LICENSE"]}
    modes = {p: 0o755 if os.access(root / p, os.X_OK) else 0o644 for p in entries}
    entries["STANDALONE.md"] = STANDALONE.format(version=version, head=head, n_up=len(upstream),
                                                 n_proof=len(proof)).encode()
    if args.message:
        entries[Path(args.message).name] = Path(args.message).read_bytes()

    out = Path(args.out)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in sorted(entries):
            info = zipfile.ZipInfo(f"{top}/{p}", date_time=when)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = (0o100000 | modes.get(p, 0o644)) << 16
            z.writestr(info, entries[p])
    digest = hashlib.sha256(out.read_bytes()).hexdigest()
    print(f"{out}: {top}/, commit {head[:7]}, {len(upstream)} files of the commit, {len(proof)} files of the proof, "
          f"{out.stat().st_size} bytes, sha256 {digest}")


if __name__ == "__main__":
    main()

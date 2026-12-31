#!/usr/bin/env bash
# Guard rail: run before every push. This repo must never contain the
# skill itself (licence: no sharing/publishing/uploading it, whole or part).
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
# No kit, no skill scripts, no zip, no skill licence/readme copies.
for p in kit scripts guide LICENSE.txt LICENSES.md VERSIONS.json ASSETS.md; do
  [ -e "$p" ] && { echo "FORBIDDEN PATH PRESENT: $p"; fail=1; }
done
find . -path ./.git -prune -o -name '*.zip' -print | grep . && fail=1
# The only .blood file allowed is our own scene.
find . -path ./.git -prune -o -name '*.blood' -print | grep -v '^\./scene/scene\.blood$' \
  && { echo "Unexpected .blood file (kit file?)"; fail=1; }
# No credentials/tokens.
grep -RInE 'ghp_[A-Za-z0-9]|github_pat_|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY' \
  --exclude-dir=.git --exclude=verify_no_skill.sh . && fail=1
[ "$fail" -eq 0 ] && echo "OK: no skill content, no credentials in repo."
exit "$fail"

#!/usr/bin/env bash
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"

fail() { echo "FAIL self_update_inflight: $1"; exit 1; }

unset REPO_PATH CONTENT_PATH SKILLS_PATH REPO_DIR CONTENT_DIR SKILLS_DIR STATE_DIR SECRET_STORE_REPO
WORK=/tmp/zoidberg-test-self-update-inflight
rm -rf /tmp/zoidberg-test-self-update-inflight
mkdir -p "$WORK"
trap 'rm -rf /tmp/zoidberg-test-self-update-inflight' EXIT
export GIT_CONFIG_GLOBAL="$WORK/gitconfig"
git config --global user.name tester
git config --global user.email tester@example.invalid
git config --global init.defaultBranch main
git config --global safe.directory '*'

BIN="$WORK/bin"
DOCKER_LOG="$WORK/docker.log"
mkdir -p "$BIN"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\nexit 0\n' "$DOCKER_LOG" > "$BIN/docker"
chmod +x "$BIN/docker"
export PATH="$BIN:$PATH"

git init -q --bare "$WORK/origin.git"
git clone -q "$WORK/origin.git" "$WORK/zoidberg" 2>/dev/null
REPO="$WORK/zoidberg"
mkdir -p "$REPO/scripts" "$REPO/lib" "$REPO/state"
printf 'state/\nlogs/\n' > "$REPO/.gitignore"
cp "$SRC/scripts/self-update.sh" "$REPO/scripts/"
cp "$SRC"/lib/{paths,repo-sync,git-failure,content-reload,setup-telegram,inflight}.sh "$REPO/lib/"
printf 'FROM scratch\n' > "$REPO/Dockerfile"
git -C "$REPO" add -A
git -C "$REPO" commit -q -m seed
git -C "$REPO" push -q origin main
git -C "$REPO" rev-parse HEAD > "$REPO/state/.deployed-build-commit"
printf 'FROM scratch\nRUN true\n' > "$REPO/Dockerfile"
git -C "$REPO" commit -q -am "dockerfile change"
git -C "$REPO" push -q origin main

run_update() { "$REPO/scripts/self-update.sh" > "$WORK/run.log" 2>&1 || true; }
rebuilt() { grep -q "compose up -d --build --force-recreate" "$DOCKER_LOG" 2>/dev/null; }

touch "$REPO/state/.social-run-build.inflight"
run_update
rebuilt && fail "rebuilt while a run was in flight: $(cat "$DOCKER_LOG")"
grep -q "rebuild deferred, in flight: cron task 'social-run-build'" "$WORK/run.log" \
  || fail "deferral not logged: $(cat "$WORK/run.log")"
echo "ok rebuild deferred while a run is in flight"

touch -d "-31 minutes" "$REPO/state/.social-run-build.inflight"
run_update
rebuilt || fail "no rebuild once the marker went stale: $(cat "$WORK/run.log")"
echo "ok rebuild runs once the in-flight marker is stale"
echo "PASS self_update_inflight"

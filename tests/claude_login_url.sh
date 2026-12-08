#!/usr/bin/env bash
# /login URL scrape: claude_login_start finds the OAuth URL the CLI prints.
# Run from repo root: bash tests/claude_login_url.sh
set -uo pipefail
cd "$(dirname "$0")/.."
source lib/claude-login.sh

fail=0
PANE=""
_claude_login_tmux() {
  [ "$1" = capture-pane ] && printf '%s\n' "$PANE"
  return 0
}
CLAUDE_LOGIN_URL_TIMEOUT=2

expect_url() { # <desc> <pane> <want>
  PANE="$2"
  local got
  got="$(claude_login_start)"
  if [ "$got" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (want '$3' got '$got')"; fail=1; fi
}

expect_url "claude.ai host (CLI 2.1.339)" \
  "If the browser didn't open, visit:
https://claude.ai/oauth/authorize?z-OUoBPEn99UGORaN03IwbfW
Paste code here if prompted >" \
  "https://claude.ai/oauth/authorize?z-OUoBPEn99UGORaN03IwbfW"

expect_url "claude.com/cai host" \
  "visit: https://claude.com/cai/oauth/authorize?code=true&client_id=abc" \
  "https://claude.com/cai/oauth/authorize?code=true&client_id=abc"

PANE="Opening browser to sign in..."
claude_login_start >/dev/null
rc=$?
if [ "$rc" = 1 ]; then echo "ok   no URL -> rc 1"; else echo "FAIL no URL (want rc=1 got rc=$rc)"; fail=1; fi

exit "$fail"

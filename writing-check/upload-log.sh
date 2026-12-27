#!/bin/bash
# upload-log.sh — copy this Mac's writing-check log to the private bsuite-handoffs repo, so the
# Sunday cloud review can read it. bsync.sh runs it every hour on Brian's Macs.
#
# It sends the last 30 days of ~/.claude/writing-check/log.jsonl to writing-check-logs/<mac>.jsonl.
# The log quotes sentences from private sessions, so it must never go to bhub, which is public.
# It works in its own small clone, so it never touches the bsuite-handoffs checkout.
# It pushes only when there are new entries, and at most once every 12 hours (--force skips the wait).
set -uo pipefail
BSUITE_DIR="${BSUITE_DIR:-$HOME/Developer/B-Suite}"
BASE="$HOME/.claude/writing-check"; LOG="$BASE/log.jsonl"
CLONE="$BASE/upload-clone"; STAMP="$BASE/last-upload"
REPO="${WRITING_LOG_REPO:-https://github.com/brhecht/bsuite-handoffs.git}"
export GIT_TERMINAL_PROMPT=0

[[ -s "$LOG" ]] || { echo "upload-log: this Mac has no writing-check log"; exit 0; }
if [[ "${1:-}" != "--force" && -f "$STAMP" && -n "$(find "$STAMP" -mmin -720 2>/dev/null)" ]]; then exit 0; fi

device="$(head -1 "$BSUITE_DIR/.bhealth-device" 2>/dev/null)"
[[ -n "$device" ]] || device="$(scutil --get ComputerName 2>/dev/null || hostname -s)"
slug="$(printf '%s' "$device" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-*//; s/-*$//')"
[[ -n "$slug" ]] || { echo "upload-log: could not name this Mac" >&2; exit 1; }
file="writing-check-logs/$slug.jsonl"

if [[ ! -d "$CLONE/.git" ]]; then
  rm -rf "$CLONE"
  git clone -q --depth 1 --filter=blob:none --sparse "$REPO" "$CLONE" || { echo "upload-log: clone failed" >&2; exit 1; }
  git -C "$CLONE" sparse-checkout set writing-check-logs || exit 1
fi
cd "$CLONE" || exit 1

for attempt in 1 2 3; do
  # Start from what GitHub has now. Another Mac may have pushed since the last attempt.
  git fetch -q --depth 1 origin main && git reset -q --hard FETCH_HEAD || { echo "upload-log: fetch failed" >&2; exit 1; }
  mkdir -p writing-check-logs
  python3 - "$LOG" "$file" <<'PY' || { echo "upload-log: could not read the log" >&2; exit 1; }
import datetime, json, sys
src, dst = sys.argv[1:3]
since = datetime.datetime.now() - datetime.timedelta(days=30)
keep = []
for line in open(src, encoding='utf-8', errors='replace'):
    try:
        if datetime.datetime.fromisoformat(json.loads(line)['ts']) >= since: keep.append(line.rstrip('\n'))
    except Exception: continue
try: old = open(dst, encoding='utf-8').read().splitlines()
except FileNotFoundError: old = []
# Entries ageing out are not worth a commit. Write only when there is something new.
if set(keep) - set(old): open(dst, 'w', encoding='utf-8').write('\n'.join(keep) + '\n')
PY
  git add -- "$file" 2>/dev/null
  if git diff --cached --quiet; then touch "$STAMP"; exit 0; fi
  git commit -q -m "writing check: log from $device" || { echo "upload-log: commit failed" >&2; exit 1; }
  if git push -q origin HEAD:main 2>/dev/null; then touch "$STAMP"; echo "upload-log: sent $file"; exit 0; fi
done
echo "upload-log: push failed three times" >&2
exit 1

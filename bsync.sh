#!/bin/bash
# bsync v2.25 — the hourly run uploads this Mac's writing-check log to the private bsuite-handoffs
#       repo (writing-check/upload-log.sh), because the Sunday writing check now runs in the cloud
#       and cannot read a file on a Mac. A failed upload is logged and never fails the sync.
# bsync v2.24 — deck-ride enrolled (Nov 13 2026). It is The Investor's Ride, a pitch-deck demo page built on the MacBook Pro on Nov 12 and stored in the private repo brhecht/deck-ride. Brian wants to work on it from the Mac mini, so every Mac now clones and pulls it.
# bsync v2.23.2 — hc-website (dead) and the five live apps builder-bot, muscle-anatomy, saturn-v-anatomy, b-personal-hub and setlist-predictor join SKIP_HANDOFF_CHECK. Brian confirmed Nov 2 2026 the five are live apps on tnb.ai/projects that do not change, so the weekly check stops listing them as missing a handoff. (The 2.23.1 commit of the same day was empty: a test run of bsync reset the mount before the edit was committed. Commit first, test from a scratch BSUITE_DIR.)
# bsync v2.23 — the hourly Mac sync no longer jams when another Mac pushes first. auto_commit_and_push
#       used to `git push` and give up on "not a fast-forward"; it now runs `git pull --rebase
#       --autostash` and pushes again, and aborts (never forces) if the rebase conflicts.
# bsync v2.22.2 — two fixes from the Nov 2 2026 MacBook Pro fleet audit. (1) The bsuite-handoffs
#       clone was --depth 1, so `git log -1 -- <app>/HANDOFF.md` returned HEAD for every file:
#       every handoff looked committed today, commits_since_handoff was always 0, and no repo
#       could ever be reported stale. It is now a full-history clone. (2) The handoff folder
#       lookup was case-sensitive, so B-Personal (handoff in b-personal/) was reported as
#       having none.
# bsync v2.22.1 — three fixes found by the Nov 2 2026 fleet audit. (1) sync_one_mount read
#       `git status --porcelain`, which wraps any path containing a space in literal quotes;
#       the backup copy and the restore then ran against a path that does not exist, so the
#       backups were empty files and stray directories named "archive appeared. It now reads
#       `-z` records. (2) The handoff-date trim used xargs, which dies on an apostrophe;
#       replaced with sed. (3) check_skills now also looks in ~/.claude/skills/synced/*/ and
#       counts a skill as matching when only its frontmatter formatting differs
#       (match_basis reports which). The JSON bsync_version string, which had stayed at
#       2.21.0 since v2.21, now follows this header.
# bsync v2.22 — HOUSE-STYLE.md. ensure_claude_md now imports bhub/HOUSE-STYLE.md (3.0, Oct 29 2026,
#       which replaced WRITING-TO-BRIAN.md) and removes the old import so the rules are not loaded
#       twice. New ensure_house_style_checks runs bhub/install-house-style.sh when the reply check,
#       the save-and-send check or the session-start updater is missing on this Mac.
# bsync v2.21 — ensure_claude_md. Keeps ~/.claude/CLAUDE.md on each Mac importing
#       bhub/WRITING-TO-BRIAN.md (Brian's writing rules for Claude, approved Oct 24 2026),
#       so every Claude Code session on every machine reads them. Local runs only; it
#       never overwrites a CLAUDE.md that already carries the import line.
# bsync v2.20.1 — .bsync-log rotation. The log was append-only since March and had
#       reached 34,850 lines; log() now keeps the newest 2,000 lines on each run.
# bsync v2.20 — --registry mode. REGISTRY.md (bsuite-handoffs) is a hand-maintained
#       inventory of every app, skill, published artifact and scheduled task Brian
#       has built, and a hand-maintained inventory drifts the same way HANDOFF-MASTER.md
#       did: nobody notices when a new thing ships without a row. `bash bsync.sh
#       --registry` is the backstop — it diffs the static REPOS[] list and
#       skills-manifest.json's skill list against what REGISTRY.md actually mentions,
#       and reports anything present in the world with no row (orphan_repos_no_row,
#       orphan_skills_no_row). Read-only: it does not rewrite REGISTRY.md. Hand-written
#       columns (stage, next) are touched only by "handoff away"; this pass only finds
#       what's missing, same spirit as check_skills' manifest_synced flag.
# bsync v2.19 — Cowork edits get committed and pushed by the Mac, not the sandbox.
#       Root cause: the Cowork FUSE mount lets git CREATE files under .git but not
#       DELETE them, so every git write from a Cowork session leaves HEAD.lock /
#       index.lock behind, and a commit made there is never pushed. Five weekly
#       voice-refresh runs (Aug 2-30) edited style-guide.md on the mount, failed or
#       never pushed, and sync_one_mount then overwrote the edits from origin (backup
#       landed in .bsync-overwritten, which is the only reason they survived).
#       Fix, two halves: (1) AUTO_COMMIT_PATHS - on the Mac hourly run, dirty files
#       under an allowlisted path get committed and any unpushed main commits get
#       pushed, before the fast-forward check; (2) sync_one_mount refuses to rewrite
#       refs/heads/main or overwrite tracked files when local main is AHEAD of origin
#       (unpushed commits), and reports unpushed-commits instead of orphaning them.
# bsync v2.18 — empty-mount detection. sync_one_mount silently `return`ed for any
#       repo with no .git, so a mount containing ZERO repos produced ZERO issues and
#       logged "parallel complete, no issues". A Cowork session connected to the
#       retired ~/Desktop/B-Suite ran green against an empty folder for months.
#       Now: count repos actually present, fail hard at zero, warn on partial.
# bsync v2.17 — scoped runs now always pull bsuite-handoffs, so handoff
#               staleness is never judged from a stale mounted copy.
# bsync v2.16 — b-line enrolled. It was a live, deployed app with a handoff in
#               bsuite-handoffs and no registry entry, so no session ever
#               audited it, and its local folder had rotted into a plain
#               directory holding pre-bugfix code while still being the folder
#               linked to Vercel. Absence from this list is silent: when a new
#               app ships, adding it here is part of shipping it.
# bsync v2.13 — pull-only degraded output: printed once, and says WHY
# bsync v2.12 — hourly pull no longer resets non-main branches or clobbers local work
# bsync v2.11 — error-handling audit: nothing fails silently any more (health block)
# bsync v2.10 — check_skills finds the manifest on Mac runs too (was Cowork-only)
# bsync v2.9 — --pull-only no longer swallows per-repo failures (see main dispatch)
# bsync v2.8 — B-Suite session bootstrap & reconciliation
# v2.8: check_skills now also reports manifest integrity per skill — source_hash,
#       bundle_hash, and manifest_synced (manifest hash == source hash). Catches the
#       silent-drift failure where a skill source/bundle is edited but the manifest
#       version+hash are not bumped (version tracking then lies). manifest_synced=false
#       is a loud flag to fix the manifest. null = externally-authored skill (no src).
# v2.7: Three bottleneck fixes that cut full bootstrap from >60s to ~10s:
#       (1) sync_mount_to_origin now fans out parallel git fetches (cap 8) instead
#           of sequential — eliminates the ~8-60s wall at session start.
#       (2) pull_repos capped at 8 concurrent clones — prevents GitHub rate-limit
#           failures that caused ~11/19 repos to fail on full runs.
#       (3) check_skills rewired to a single Python subprocess that reads all skills
#           from skills-manifest.json — drops hardcoded TRACKED_SKILLS, picks up
#           new manifest entries automatically (e.g. the June 8 +9 skills patch).
# v2.6: --app=name1,name2 flag scopes pull/handoff/mount-sync to listed apps
#       (bhub always included). Cuts a typical session bootstrap from ~45s to
#       ~8s by cloning 2 repos instead of 15. sync_mount_to_origin skipped in
#       scoped mode (focused work doesn't need fleet-wide mount sync).
#       Also fixes the spurious "No such file or directory" stderr leakage in
#       sync_mount_to_origin's file-restore path (now mkdir -p before write).
# v2.5: sync_mount_to_origin() — auto-fast-forward the mounted .git after Cowork
#       pushes, so the Mac's working tree never shows phantom "modified" state
#       from edits Cowork made directly on the mount. Eliminates the need to ever
#       run `git pull` on the Mac terminal. Auto-runs at start of every Cowork
#       bsync, also exposed as --sync-mount for explicit post-push invocation.
# v2.4: Pre-flight clean_stale_locks() — scrub orphan .git/*.lock* files >5min old
#       on Mac side every run (so launchd auto-pull also auto-cleans the FUSE-stuck
#       orphans Cowork can't delete).
# v2.3: Suppress stale .git/index.lock warnings in Cowork mode (FUSE mount blocks
#       rm of Mac-owned files, so stale locks pile up forever; only fresh locks matter).
# Pulls all repos (in parallel), cross-checks handoffs against git history,
# reconciles skills, rebuilds master.
# Claude executes this at session start, reads the JSON output, acts on findings.
# Also runs on Mac via LaunchAgent (--pull-only) or manually.
#
# v2.2 change: pull_repos now runs all 14 clones in parallel. Cuts handoff-here
# time from ~23s to ~5s in Cowork.
#
# Usage:
#   bash bsync.sh                    # Full bootstrap (pulls + handoff check + skills check)
#   bash bsync.sh --app=name1,name2  # Scoped bootstrap — only pull bhub + listed apps.
#                                    # Use for focused sessions; ~5x faster than full.
#   bash bsync.sh --pull-only        # Just pull all repos (LaunchAgent mode)
#   bash bsync.sh --status           # Report status without pulling (fast, offline)
#   bash bsync.sh --sync-mount       # Cowork-only: fast-forward mounted .git to origin
#                                    # after a push (so Mac sees clean state)

set -uo pipefail

# --- Config ---
# Detect environment: Cowork VM vs local Mac
if [[ -d "/sessions" ]]; then
  BSUITE_DIR="${BSUITE_DIR:-$(find /sessions -maxdepth 3 -name 'B-Suite' -type d 2>/dev/null | head -1)}"
  # Use session-unique work dir to avoid stale /tmp dirs from previous sessions
  SESSION_ID=$(echo "$BSUITE_DIR" | grep -o '/sessions/[^/]*' | cut -d'/' -f3)
  WORK_DIR="/tmp/bsync-${SESSION_ID:-$$}"
  ENV="cowork"
else
  BSUITE_DIR="${BSUITE_DIR:-$HOME/Developer/B-Suite}"
  WORK_DIR="/tmp/bsync-work"
  ENV="local"
fi

if [[ -z "$BSUITE_DIR" ]]; then
  echo '{"error": "B-Suite directory not found. Mount ~/Developer/B-Suite or set BSUITE_DIR."}'
  exit 1
fi

# --- Mount population state (v2.18) ---
MOUNT_PRESENT=0
MOUNT_MISSING=0
MOUNT_MISSING_LIST=""
MOUNT_EMPTY=false

# Deprecated-path guard. Only fires on Mac/host runs: inside Cowork the host folder
# is remapped to /sessions/<id>/mnt/B-Suite, so the real path is invisible from here.
# The empty-mount check below is what catches the Desktop case in Cowork.
case "$BSUITE_DIR" in
  */Desktop/B-Suite|*/Desktop/B-Suite/)
    echo "bsync: WARNING - $BSUITE_DIR is the RETIRED iCloud path (superseded March 12, 2026 by ~/Developer/B-Suite). Repos here are stale or absent." >&2
    ;;
esac

TOKEN_FILE="$BSUITE_DIR/.git-token"
LOG_FILE="$BSUITE_DIR/.bsync-log"
OUTPUT_FILE="$WORK_DIR/bsync-report.json"

# Repo registry: folder:github-repo[:base-relative-to-BSUITE_DIR]
# Default base is "." (repo lives at $BSUITE_DIR/$folder). Use ".." for sibling
# repos that live alongside B-Suite under ~/Developer/ (not inside B-Suite/).
REPOS=(
  "things-app:brhecht/things-app"
  "brain-inbox:brhecht/brain-inbox"
  "content-calendar:brhecht/content-calendar"
  "b-marketing:brhecht/b-marketing"
  "b-people:brhecht/b-people"
  "b-resources:brhecht/b-resources"
  "bhub:brhecht/bhub"
  "eddy:brhecht/eddy-tracker"
  "hc-funnel:brhecht/hc-funnel"
  "hc-strategy:brhecht/hc-strategy"
  "tnb-strategy:brhecht/tnb-strategy"
  "tnb-2027:brhecht/tnb-2027"
  "hc-website:brhecht/hc-website"
  "tnb-website:brhecht/tnb-website"
  "pitch-scorer:brhecht/pitch-scorer"
  "builder-bot:brhecht/builder-bot"
  "bsuite-handoffs:brhecht/bsuite-handoffs"
  "b-line:brhecht/b-line"
  "deck-ride:brhecht/deck-ride"
  # Sibling repos under ~/Developer/ (alongside B-Suite/, not inside it)
  "muscle-anatomy:brhecht/muscle-anatomy:.."
  "saturn-v-anatomy:brhecht/saturn-v-anatomy:.."
  "B-Personal:brhecht/b-personal:.."
  "b-personal-hub:brhecht/b-personal-hub:.."
  "photo-cull:brhecht/photo-cull:.."
  "setlist-predictor:brhecht/setlist-predictor:.."
)

# Helper: resolve the local mount path for a repo entry.
# Entry format: folder:github[:base_rel]. Default base_rel = "." (use $BSUITE_DIR
# as-is); ".." places the repo alongside B-Suite under ~/Developer/.
# Echoes the absolute path with .. resolved.
repo_dir_for() {
  local entry="$1"
  local folder rest base_rel
  folder="${entry%%:*}"
  rest="${entry#*:}"           # strip folder
  # github is always second field; we don't need it here
  if [[ "$rest" == *:* ]]; then
    base_rel="${rest##*:}"
  else
    base_rel="."
  fi
  if [[ "$base_rel" == "." ]]; then
    echo "$BSUITE_DIR/$folder"
  elif [[ "$base_rel" == ".." ]]; then
    # Sibling repo under ~/Developer/ (alongside B-Suite, not inside it).
    # On host, BSUITE_DIR=~/Developer/B-Suite so the sibling is at $(dirname BSUITE_DIR)/$folder.
    # In Cowork, folders are mounted flat at /sessions/.../mnt/, so the sibling
    # lives at $(dirname BSUITE_DIR)/Developer/$folder (when Developer is mounted).
    local parent
    parent="$(dirname "$BSUITE_DIR")"
    if [[ -d "$parent/Developer/$folder/.git" ]]; then
      echo "$parent/Developer/$folder"
    else
      echo "$parent/$folder"
    fi
  else
    echo "$BSUITE_DIR/$base_rel/$folder"
  fi
}

# Helper: extract github "owner/repo" from an entry (handles 2- or 3-field form).
github_for() {
  local entry="$1"
  local rest="${entry#*:}"      # strip folder → "github[:base]"
  echo "${rest%%:*}"
}

# Skip deep handoff check on dormant/archived repos and on the handoffs repo itself
SKIP_HANDOFF_CHECK="pitch-scorer b-marketing hc-strategy bsuite-handoffs hc-website builder-bot muscle-anatomy saturn-v-anatomy b-personal-hub setlist-predictor"

# v2.19: paths the Mac hourly run may commit + push on its own when they are dirty on
# main. Format: folder:relative/path. Scope deliberately narrow: only files that
# scheduled/Cowork sessions write and that have no human review step. Anything not
# listed is left alone exactly as before (reported skipped_unsafe if dirty).
AUTO_COMMIT_PATHS=(
  "bhub:skills/src/create-content-references"
)

# Argument parsing: positional MODE flag + optional --app=name1,name2 anywhere
MODE="full"
APPS=""
for arg in "$@"; do
  case "$arg" in
    --app=*) APPS="${arg#--app=}" ;;
    --pull-only|--status|--sync-mount|--registry) MODE="$arg" ;;
    *) ;;
  esac
done
# Build APPS_FILTER as a space-padded string for fast lookup; bhub always included.
APPS_FILTER=""
if [[ -n "$APPS" ]]; then
  # bsuite-handoffs is always in scope, like bhub. Without it a scoped run never
  # pulls a fresh copy and check_handoffs silently falls back to the MOUNTED
  # bsuite-handoffs, which can be many commits behind — so an app whose handoff
  # was written since the mount last synced gets reported as handoff_exists:false.
  # That is a lie that reads exactly like "nobody has handed this off", which is
  # the one thing this check exists to tell you the truth about. (b-line, 30 Aug.)
  APPS_FILTER=" $(echo "$APPS" | tr ',' ' ') bhub bsuite-handoffs "
fi

# is_app_in_scope folder
# Returns 0 if folder should be processed, 1 otherwise.
# When APPS_FILTER is empty, everything is in scope.
is_app_in_scope() {
  [[ -z "$APPS_FILTER" ]] && return 0
  [[ "$APPS_FILTER" == *" $1 "* ]] && return 0
  return 1
}

# --- Helpers ---
mkdir -p "$WORK_DIR"

# Keep .bsync-log bounded: trim to the newest 2,000 lines once per run (v2.20.1).
if [ -f "$LOG_FILE" ] && [ "$(wc -l < "$LOG_FILE" 2>/dev/null || echo 0)" -gt 2000 ]; then
  tail -n 2000 "$LOG_FILE" > "$LOG_FILE.tmp" 2>/dev/null && mv -f "$LOG_FILE.tmp" "$LOG_FILE" 2>/dev/null || true
fi

log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S'): $1" >> "$LOG_FILE" 2>/dev/null || true
}

json_escape() {
  printf '%s' "$1" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()), end="")'
}

# --- Step 0: Git credentials ---
setup_git() {
  if [[ ! -f "$TOKEN_FILE" ]]; then
    echo '{"error": "git-token not found at '"$TOKEN_FILE"'. Generate a classic PAT at github.com/settings/tokens (repo scope) and save to .git-token in B-Suite root."}'
    exit 1
  fi
  TOKEN=$(cat "$TOKEN_FILE" | tr -d '[:space:]')
  git config --global credential.helper store 2>/dev/null
  echo "https://brhecht:${TOKEN}@github.com" > ~/.git-credentials 2>/dev/null
  git config --global user.name "brhecht" 2>/dev/null
  git config --global user.email "brhnyc1970@gmail.com" 2>/dev/null
  log "Git credentials configured"
}

# --- Step 0b: Credential pre-flight (v2.11) ---
# Two failure modes that were completely invisible before this:
#   1. An expired PAT in .git-token. setup_git writes it without validating, then
#      every later fetch fails per-repo with an auth error nobody reads.
#   2. A credential baked into a repo's origin URL (https://user:TOKEN@github.com/..).
#      Those URLs BYPASS the credential helper entirely, so a stale embedded token
#      keeps failing forever even after .git-token is rotated. That is exactly how
#      tnb-website, hc-strategy and tnb-strategy stopped syncing for ~8 weeks while
#      every run reported success. Nothing in bsync looked for it.
CRED_TOKEN_OK="unknown"
CRED_EMBEDDED=""
preflight_credentials() {
  # Never let an hourly cron hang: no interactive prompt, and bail on a dead socket.
  export GIT_TERMINAL_PROMPT=0
  export GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=15
  # Reachability first, so we can tell "token rejected" apart from "no network".
  if ! git ls-remote https://github.com/brhecht/bhub.git HEAD >/dev/null 2>&1; then
    CRED_TOKEN_OK="unreachable"
    log "PREFLIGHT: github.com unreachable - skipping credential validation"
  elif git ls-remote "https://brhecht:${TOKEN}@github.com/brhecht/bsuite-handoffs.git" HEAD >/dev/null 2>&1; then
    CRED_TOKEN_OK="true"
  else
    CRED_TOKEN_OK="false"
    log "PREFLIGHT: the token in $TOKEN_FILE was REJECTED by GitHub (expired or revoked)"
  fi

  local entry folder dir url embedded
  for entry in "${REPOS[@]}"; do
    folder="${entry%%:*}"
    dir="$(repo_dir_for "$entry")"
    [[ -d "$dir/.git" ]] || continue
    url="$(git -C "$dir" remote get-url origin 2>/dev/null)" || continue
    # Must be an https URL with an embedded user:secret. Plain https and ssh
    # (git@github.com:owner/repo) both correctly fall through here -- an earlier
    # draft of this check matched "@github.com" and false-flagged every ssh remote.
    [[ "$url" == https://*:*@github.com/* ]] || continue
    embedded="$(printf '%s' "$url" | sed -E 's#https://[^:]*:([^@]*)@.*#\1#')"
    if [[ "$embedded" != "$TOKEN" ]]; then
      CRED_EMBEDDED="$CRED_EMBEDDED $folder"
      log "PREFLIGHT: $folder origin URL carries a credential that does NOT match .git-token"
    fi
  done
  CRED_EMBEDDED="${CRED_EMBEDDED# }"
}

# --- Step 1: Pull all repos (in parallel) ---
# Each repo is cloned/pulled in its own background subshell, writing a JSON
# fragment to a temp file. After all finish, fragments are concatenated in
# REPOS-array order so output is deterministic.

# v2.19: Mac-only. Commit dirty allowlisted paths on main, then push any unpushed
# main commits. Runs BEFORE the fast-forward safety check so that work written by
# a Cowork/scheduled session (which cannot reliably commit or push through the FUSE
# mount) reaches origin instead of sitting as "dirty" or "ahead" forever and then
# getting overwritten. Echoes a short note for the detail field, or nothing.
auto_commit_and_push() {
  local folder="$1"
  local repo_dir="$2"
  local note=""
  local cur_branch
  cur_branch=$(cd "$repo_dir" && git rev-parse --abbrev-ref HEAD 2>/dev/null)
  [[ "$cur_branch" != "main" && "$cur_branch" != "master" ]] && return 0

  local entry rel dirty
  for entry in "${AUTO_COMMIT_PATHS[@]}"; do
    [[ "${entry%%:*}" != "$folder" ]] && continue
    rel="${entry#*:}"
    dirty=$(cd "$repo_dir" && git status --porcelain -- "$rel" 2>/dev/null | wc -l | tr -d ' ')
    if [[ "${dirty:-0}" -gt 0 ]]; then
      if (cd "$repo_dir" && git add -- "$rel" && git commit -q -m "bsync auto-commit: $rel ($dirty file(s) edited by a Cowork/scheduled session)" 2>/dev/null); then
        note="${note:+$note; }auto-committed $dirty file(s) under $rel"
        log "$folder: auto-committed $dirty file(s) under $rel"
      else
        note="${note:+$note; }auto-commit FAILED for $rel"
        log "$folder: auto-commit FAILED for $rel"
      fi
    fi
  done

  local ahead_n
  ahead_n=$(cd "$repo_dir" && git rev-list --count "origin/$cur_branch..HEAD" 2>/dev/null || echo 0)
  if [[ "${ahead_n:-0}" -gt 0 ]]; then
    local out
    if out=$(cd "$repo_dir" && git push origin "$cur_branch" 2>&1); then
      note="${note:+$note; }pushed $ahead_n commit(s)"
      log "$folder: pushed $ahead_n unpushed commit(s) to origin/$cur_branch"
    elif echo "$out" | grep -qi -E 'fast-forward|rejected|fetch first'; then
      # v2.23: another Mac pushed first. Rebase our commits onto origin and push again,
      # instead of failing every hour until someone intervenes (Nov 2 2026: 5 MacBook Pro
      # commits sat unpushed from 7:21 AM). A conflicting rebase is aborted, never forced.
      if (cd "$repo_dir" && git pull -q --rebase --autostash origin "$cur_branch" >/dev/null 2>&1); then
        if out=$(cd "$repo_dir" && git push origin "$cur_branch" 2>&1); then
          note="${note:+$note; }rebased and pushed $ahead_n commit(s)"
          log "$folder: rebased onto origin/$cur_branch and pushed $ahead_n commit(s)"
        else
          note="${note:+$note; }push FAILED after rebase ($ahead_n unpushed): $(echo "$out" | tail -1)"
          log "$folder: push FAILED after rebase with $ahead_n unpushed commit(s): $(echo "$out" | tail -1)"
        fi
      else
        (cd "$repo_dir" && git rebase --abort >/dev/null 2>&1; git stash list | head -0)
        note="${note:+$note; }rebase conflict, left unpushed ($ahead_n commit(s)): needs a look"
        log "$folder: rebase onto origin/$cur_branch conflicted, aborted; $ahead_n commit(s) left unpushed"
      fi
    else
      note="${note:+$note; }push FAILED ($ahead_n unpushed): $(echo "$out" | tail -1)"
      log "$folder: push FAILED with $ahead_n unpushed commit(s): $(echo "$out" | tail -1)"
    fi
  fi
  [[ -n "$note" ]] && echo "$note"
  return 0
}

# Clone/pull one repo and write JSON fragment to $3. Safe to run in parallel.
pull_one_repo() {
  local folder="$1"
  local github="$2"
  local out_file="$3"
  local repo_dir="$4"
  local status="skipped"
  local detail=""
  local path="$repo_dir"

  if [[ "$ENV" == "cowork" ]]; then
    # Cowork sandbox: always clone fresh to /tmp (shallow = fast).
    # Exception: reuse the Phase 1 bhub clone if it exists — Phase 1 already
    # cloned bhub to /tmp/bhub-bootstrap, so cloning it again here is pure waste.
    local tmp_dir="$WORK_DIR/$folder"
    if [[ "$folder" == "bhub" && -d "/tmp/bhub-bootstrap/.git" ]]; then
      status="ok"
      path="/tmp/bhub-bootstrap"
    else
      [[ -d "$tmp_dir" ]] && rm -rf "$tmp_dir"
      # v2.22.2: bsuite-handoffs is cloned with full history. check_handoffs dates each
      # HANDOFF.md by its last commit, and a --depth 1 clone reports HEAD for every file,
      # so every handoff looked written today and the staleness check never fired.
      local depth_args=(--depth 1)
      [[ "$folder" == "bsuite-handoffs" ]] && depth_args=()
      if git clone "${depth_args[@]}" "https://github.com/${github}.git" "$tmp_dir" 2>/dev/null; then
        status="ok"
        path="$tmp_dir"
      else
        status="failed"
        detail="Clone to $WORK_DIR failed"
      fi
    fi
  elif [[ -d "$repo_dir/.git" ]]; then
    # Local Mac: fetch, then fast-forward ONLY when it is provably safe.
    #
    # v2.12 - this was `git fetch origin && git reset --hard origin/main`, run hourly by
    # launchd against every repo on every Mac. `git reset --hard origin/main` resets
    # WHATEVER BRANCH IS CHECKED OUT to main's tip. On a machine sitting on a feature
    # branch that is how you lose the branch. The MacBook Pro has tnb-website on
    # `learn-prototype` with 32 unpushed commits; the only reason they still exist is
    # that the fetch ahead of the reset kept failing on an expired embedded token, so the
    # && short-circuited. Repairing that token - the obvious next step - would have
    # destroyed them on the following hourly run. It also discarded uncommitted tracked
    # edits without a word.
    #
    # Now: fast-forward only on main/master, only when clean, only when not ahead.
    # Anything else is reported as skipped_unsafe and left completely alone.
    rm -f "$repo_dir/.git/index.lock" "$repo_dir/.git/HEAD.lock" "$repo_dir/.git/ORIG_HEAD.lock" 2>/dev/null
    local output cur_branch ahead_n dirty_n auto_note
    cur_branch=$(cd "$repo_dir" && git rev-parse --abbrev-ref HEAD 2>/dev/null)
    if ! output=$(cd "$repo_dir" && git fetch origin 2>&1); then
      status="failed"
      detail=$(echo "$output" | head -3)
    elif [[ "$cur_branch" != "main" && "$cur_branch" != "master" ]]; then
      status="skipped_unsafe"
      detail="on branch '$cur_branch', not main - refusing to reset, that would destroy the branch"
    else
      # v2.19: land Cowork/scheduled edits first (allowlisted paths only), push anything
      # unpushed, THEN decide whether a fast-forward is safe.
      auto_note=$(auto_commit_and_push "$folder" "$repo_dir")
      ahead_n=$(cd "$repo_dir" && git rev-list --count "origin/$cur_branch..HEAD" 2>/dev/null || echo 0)
      dirty_n=$(cd "$repo_dir" && git status --porcelain 2>/dev/null | grep -v '^??' | wc -l | tr -d ' ')
      if [[ "${ahead_n:-0}" -gt 0 ]]; then
        status="skipped_unsafe"
        detail="$ahead_n unpushed commit(s) on $cur_branch - refusing to reset, push or review them first"
      elif [[ "${dirty_n:-0}" -gt 0 ]]; then
        status="skipped_unsafe"
        detail="$dirty_n uncommitted change(s) - refusing to reset"
      else
        output=$(cd "$repo_dir" && git reset --hard "origin/$cur_branch" 2>&1) && status="ok" || {
          status="failed"
          detail=$(echo "$output" | head -3)
        }
      fi
      [[ -n "$auto_note" ]] && detail="${auto_note}${detail:+; $detail}"
    fi
  else
    # Repo doesn't exist locally — clone to /tmp
    [[ -d "$WORK_DIR/$folder" ]] && rm -rf "$WORK_DIR/$folder"
    if git clone "https://github.com/${github}.git" "$WORK_DIR/$folder" 2>/dev/null; then
      status="cloned_to_tmp"
      path="$WORK_DIR/$folder"
    else
      status="clone_failed"
      detail="Not local, clone failed"
    fi
  fi

  printf '    {"repo": "%s", "github": "%s", "status": "%s", "path": %s, "detail": %s}' \
    "$folder" "$github" "$status" "$(json_escape "$path")" "$(json_escape "${detail:-}")" \
    > "$out_file"
}

pull_repos() {
  local frag_dir="$WORK_DIR/pull-fragments"
  mkdir -p "$frag_dir"
  rm -f "$frag_dir"/*.json 2>/dev/null

  # Fan out clones in parallel, capped at 8 to avoid GitHub rate-limit failures.
  # Previous uncapped approach (19 simultaneous) caused ~11/19 repos to fail.
  local MAX_PARALLEL=8
  local pids=()
  for entry in "${REPOS[@]}"; do
    local folder="${entry%%:*}"
    local github="$(github_for "$entry")"
    local repo_dir="$(repo_dir_for "$entry")"
    is_app_in_scope "$folder" || continue
    pull_one_repo "$folder" "$github" "$frag_dir/${folder}.json" "$repo_dir" &
    pids+=($!)
    # When we hit the cap, wait for the oldest job before spawning the next.
    if [[ ${#pids[@]} -ge $MAX_PARALLEL ]]; then
      wait "${pids[0]}" 2>/dev/null || true
      pids=("${pids[@]:1}")
    fi
  done

  # Wait for remaining in-flight jobs
  for pid in "${pids[@]}"; do
    wait "$pid" 2>/dev/null || true
  done

  # Emit fragments in REPOS order. Out-of-scope repos never wrote a fragment,
  # so the file-existence guard naturally filters them out.
  local first="true"
  for entry in "${REPOS[@]}"; do
    local folder="${entry%%:*}"
    is_app_in_scope "$folder" || continue
    local frag="$frag_dir/${folder}.json"
    if [[ -f "$frag" ]]; then
      [[ "$first" == "true" ]] && first="false" || echo ","
      cat "$frag"
      log "$folder: emitted"
    fi
  done
}

# --- Step 2: Handoff reconciliation ---
# Compare each HANDOFF.md date against git log. If commits are newer, report as stale
# with commit summaries so Claude can auto-reconcile.
check_handoffs() {
  local first="true"
  # v2.11: if bsuite-handoffs isn't available, say so ONCE instead of emitting
  # handoff_exists:false / stale:true for every repo in the fleet. That looked like
  # 15 stale handoffs when the truth was "the handoffs repo is not cloned here".
  if [[ ! -d "$WORK_DIR/bsuite-handoffs/.git" && ! -d "$BSUITE_DIR/bsuite-handoffs/.git" ]]; then
    printf '    {"error": "bsuite-handoffs repo not available - handoff staleness NOT checked", "searched": ["%s", "%s"]}' \
      "$WORK_DIR/bsuite-handoffs" "$BSUITE_DIR/bsuite-handoffs"
    log "check_handoffs: bsuite-handoffs not found - staleness NOT checked"
    return
  fi
  for entry in "${REPOS[@]}"; do
    local folder="${entry%%:*}"
    local github="$(github_for "$entry")"

    # Skip dormant repos
    if echo "$SKIP_HANDOFF_CHECK" | grep -qw "$folder"; then
      continue
    fi

    # Skip out-of-scope repos when --app= filter is active
    is_app_in_scope "$folder" || continue

    # Find the repo — prefer /tmp clone (guaranteed fresh), fall back to mounted
    local repo_path=""
    if [[ -d "$WORK_DIR/$folder/.git" ]]; then
      repo_path="$WORK_DIR/$folder"
    elif [[ -d "$(repo_dir_for "$entry")/.git" ]]; then
      repo_path="$(repo_dir_for "$entry")"
    else
      # v2.11: was a bare `continue`, so a repo that failed to clone AND isn't on
      # disk just vanished from the report. "No stale handoffs" then silently meant
      # "we could not look".
      [[ "$first" == "true" ]] && first="false" || echo ","
      printf '    {"repo": "%s", "error": "repo not found locally or in work dir - handoff NOT checked"}' "$folder"
      continue
    fi

    # HANDOFFs now live in a dedicated private repo (bsuite-handoffs)
    # to avoid leaking strategy/architecture from any public app repo.
    # See migration entry in bsuite-handoffs/HANDOFF-MASTER.md (May 25, 2026).
    local handoffs_repo=""
    if [[ -d "$WORK_DIR/bsuite-handoffs/.git" ]]; then
      handoffs_repo="$WORK_DIR/bsuite-handoffs"
    elif [[ -d "$BSUITE_DIR/bsuite-handoffs/.git" ]]; then
      handoffs_repo="$BSUITE_DIR/bsuite-handoffs"
    fi

    local handoff_file="$handoffs_repo/$folder/HANDOFF.md"
    # v2.22.2: match the handoff folder case-insensitively (B-Personal's handoff is in b-personal/).
    if [[ ! -f "$handoff_file" && -n "$handoffs_repo" ]]; then
      local alt_dir
      alt_dir=$(find "$handoffs_repo" -mindepth 1 -maxdepth 1 -type d -iname "$folder" 2>/dev/null | head -1)
      [[ -n "$alt_dir" && -f "$alt_dir/HANDOFF.md" ]] && handoff_file="$alt_dir/HANDOFF.md"
    fi
    local handoff_exists="false"
    local handoff_date=""
    local handoff_commit_date=""
    local handoff_commit_ts=""   # v2.22.2: drift = app commits on a later New York day than the handoff's last commit
    local latest_commit_date=""
    local latest_commit_msg=""
    local commits_since_handoff=0
    local recent_commits=""
    local stale="false"

    if [[ -n "$handoffs_repo" && -f "$handoff_file" ]]; then
      handoff_exists="true"
      handoff_date=$(grep -i 'last updated' "$handoff_file" 2>/dev/null | head -1 | sed 's/.*[Ll]ast [Uu]pdated[: ]*//' | sed 's/\*.*//' | sed 's/~.*//' | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')
    fi

    # Handoff commit date comes from the bsuite-handoffs repo
    if [[ -n "$handoffs_repo" ]] && cd "$handoffs_repo" 2>/dev/null; then
      handoff_commit_ts=$(TZ=America/New_York git log -1 --format="%ad" --date=iso-local -- "${handoff_file#$handoffs_repo/}" 2>/dev/null)
      handoff_commit_date=$(echo "$handoff_commit_ts" | cut -d' ' -f1)
    fi

    # App-code commit dates come from the app repo
    if cd "$repo_path" 2>/dev/null; then
      latest_commit_date=$(git log -1 --format="%ai" 2>/dev/null | cut -d' ' -f1)
      latest_commit_msg=$(git log -1 --format="%s" 2>/dev/null)

      if [[ -n "$handoff_commit_date" ]]; then
        commits_since_handoff=$(TZ=America/New_York git log --oneline --after="${handoff_commit_date} 23:59:59" 2>/dev/null | wc -l | xargs)
      elif [[ "$handoff_exists" == "true" ]]; then
        commits_since_handoff=$(git log --oneline -20 2>/dev/null | wc -l | xargs)
      fi

      if [[ $commits_since_handoff -gt 0 ]]; then
        stale="true"
        if [[ -n "$handoff_commit_date" ]]; then
          recent_commits=$(TZ=America/New_York git log --oneline --after="${handoff_commit_date} 23:59:59" --format="%h %s" 2>/dev/null | head -15)
        else
          recent_commits=$(git log --oneline -10 --format="%h %s" 2>/dev/null)
        fi
      fi
      if [[ "$handoff_exists" == "false" ]]; then
        stale="true"
        recent_commits=$(git log --oneline -10 --format="%h %s" 2>/dev/null)
      fi
    fi

    [[ "$first" == "true" ]] && first="false" || echo ","
    printf '    {"repo": "%s", "handoff_exists": %s, "handoff_date": %s, "handoff_commit_date": %s, "latest_commit_date": %s, "commits_since_handoff": %d, "stale": %s, "recent_commits": %s}' \
      "$folder" "$handoff_exists" "$(json_escape "${handoff_date:-}")" "$(json_escape "${handoff_commit_date:-}")" \
      "$(json_escape "${latest_commit_date:-}")" "$commits_since_handoff" "$stale" "$(json_escape "${recent_commits:-}")"
  done
}

# --- Step 3: Skills check ---
# Single Python subprocess reads the full manifest and checks all skills at once.
# Previously: 2 python3 calls per skill (for hash + version) = N×2 subprocess spawns.
# Now: 1 call total, regardless of how many skills are in the manifest.
# TRACKED_SKILLS variable removed — manifest is the source of truth for which skills
# to check. Add a skill to skills-manifest.json and it's automatically checked here.
check_skills() {
  local manifest="${MANIFEST_FILE:-}"
  # v2.10: search every location bhub can actually live, in order of freshness.
  # Previously this fell back to $WORK_DIR/bhub/... and nowhere else. $WORK_DIR is only
  # populated in Cowork mode, where pull_one_repo clones bhub to /tmp. On a Mac run,
  # pull_one_repo takes the "elif [[ -d $repo_dir/.git ]]" branch and fetch+resets the
  # LOCAL bhub at $BSUITE_DIR/bhub, never writing $WORK_DIR/bhub at all. So on every
  # Mac run the manifest was "not found" and the skill-version gate -- which is meant to
  # BLOCK work on an outdated skill -- silently checked nothing. Same silent-failure
  # class as the v2.9 --pull-only bug.
  if [[ -z "$manifest" || ! -f "$manifest" ]]; then
    local _cand
    # v2.15: /tmp/bhub-bootstrap moved LAST. It is a --depth 1 clone taken at
    # the top of a session by the handoff skill and is never refreshed. If that
    # session then edits a skill and pushes, every later bsync run in the same
    # session read the stale bootstrap manifest, reported the OLD expected
    # version, and returned match=true against the user's already-installed old
    # skill -- so the version gate that exists to BLOCK work on an outdated
    # skill silently waved it through. Found Aug 16 2026 right after shipping
    # handoff 3.9.0: bsync kept reporting 3.8.0/match=true. The tell was
    # manifest_synced=false, the backstop added in 3.8.0, doing its job.
    # WORK_DIR and BSUITE_DIR/bhub are both synced during the run; the
    # bootstrap clone is only a fallback for when neither exists.
    for _cand in "$WORK_DIR/bhub/skills/skills-manifest.json" \
                 "$BSUITE_DIR/bhub/skills/skills-manifest.json" \
                 "/tmp/bhub-bootstrap/skills/skills-manifest.json"; do
      if [[ -f "$_cand" ]]; then manifest="$_cand"; break; fi
    done
  fi
  if [[ ! -f "$manifest" ]]; then
    log "check_skills: no manifest in WORK_DIR, BSUITE_DIR/bhub, or /tmp/bhub-bootstrap"
    echo '    {"error": "skills-manifest.json not found in any known bhub location"}'
    return
  fi

  python3 - "$manifest" "$BSUITE_DIR/bhub/skills" "$WORK_DIR/bhub/skills" <<'PYEOF'
import json, sys, hashlib, glob, os, zipfile, re

def body_md5(raw):
    """MD5 of a SKILL.md with its frontmatter removed. A skill saved from a card gets its
    frontmatter rewritten by the editor (quoting, wrapping), so the whole-file hash differs
    even when the instructions are identical."""
    text = raw.decode('utf-8', 'replace').replace('\r\n', '\n')
    m = re.match(r'^---\n.*?\n---\n(.*)$', text, re.S)
    body = (m.group(1) if m else text).strip()
    return hashlib.md5(body.encode('utf-8')).hexdigest()

manifest_path = sys.argv[1]
install_dirs  = sys.argv[2:]

with open(manifest_path) as f:
    manifest = json.load(f)

skills = manifest.get('skills', {})
rows = []

for skill_name in sorted(skills):
    info           = skills[skill_name]
    expected_hash  = info.get('hash', 'unknown')
    expected_ver   = info.get('version', 'unknown')

    # Find installed SKILL.md (one glob per search path; stop at first hit)
    installed_hash = 'not_found'
    installed_body_hash = 'not_found'
    # v2.22.1: the account-synced skills live under ~/.claude/skills/synced/<account-id>/<skill>/,
    # which the two older patterns never looked in, so every skill reported not_found.
    for pattern in [f'/sessions/*/mnt/.claude/skills/{skill_name}/SKILL.md',
                    os.path.expanduser(f'~/.claude/skills/{skill_name}/SKILL.md'),
                    os.path.expanduser(f'~/.claude/skills/synced/*/{skill_name}/SKILL.md')]:
        matches = glob.glob(pattern)
        if matches:
            with open(matches[0], 'rb') as fh:
                raw = fh.read()
            installed_hash = hashlib.md5(raw).hexdigest()
            installed_body_hash = body_md5(raw)
            break

    match = installed_hash == expected_hash
    match_basis = 'full_file' if match else 'none'

    # Find .skill bundle for the install link
    install_path = ''
    for d in install_dirs:
        candidate = f'{d}/{skill_name}.skill'
        if os.path.exists(candidate):
            install_path = candidate
            break

    # Manifest integrity: does the manifest hash still match the skill's SOURCE and built BUNDLE?
    # Catches the silent-drift failure mode where a skill's source/bundle is edited but the
    # manifest version+hash are NOT bumped, so version tracking quietly lies (the a81d1e3 bug).
    source_hash = 'not_found'
    source_body_hash = 'not_found'
    for d in reversed(install_dirs):  # prefer the freshly-pulled work-dir copy as source of truth
        cand = f'{d}/src/{skill_name}-SKILL.md'
        if os.path.exists(cand):
            with open(cand, 'rb') as fh:
                raw = fh.read()
            source_hash = hashlib.md5(raw).hexdigest()
            source_body_hash = body_md5(raw)
            break
    # Same instructions, different frontmatter formatting: count it as a match.
    if (not match and source_body_hash != 'not_found' and installed_body_hash == source_body_hash
            and source_hash == expected_hash):
        match = True
        match_basis = 'body_only'
    bundle_hash = 'not_found'
    if install_path:
        try:
            with zipfile.ZipFile(install_path) as z:
                bundle_hash = hashlib.md5(z.read(f'{skill_name}/SKILL.md')).hexdigest()
        except Exception:
            bundle_hash = 'not_found'
    if source_hash == 'not_found':
        manifest_synced = 'null'   # no source file to check (e.g. externally-authored skill)
    else:
        manifest_synced = 'true' if source_hash == expected_hash else 'false'

    rows.append(
        f'    {{"skill": {json.dumps(skill_name)}, '
        f'"expected_version": {json.dumps(expected_ver)}, '
        f'"expected_hash": {json.dumps(expected_hash)}, '
        f'"installed_hash": {json.dumps(installed_hash)}, '
        f'"match": {"true" if match else "false"}, '
        f'"match_basis": {json.dumps(match_basis)}, '
        f'"source_hash": {json.dumps(source_hash)}, '
        f'"bundle_hash": {json.dumps(bundle_hash)}, '
        f'"manifest_synced": {manifest_synced}, '
        f'"install_path": {json.dumps(install_path)}}}'
    )

print(',\n'.join(rows))
PYEOF
}

check_registry() {
  # v2.20: read-only orphan detector for REGISTRY.md. See header comment. Does NOT
  # rewrite REGISTRY.md -- stage/next are hand-written at "handoff away" and this
  # pass never touches them. A name counts as present if it appears anywhere in
  # REGISTRY.md as a table cell or in backticks; loose on purpose, this is a
  # diagnostic, not a parser the file has to format itself to satisfy.
  local registry=""
  for _cand in "$WORK_DIR/bsuite-handoffs/REGISTRY.md" "$BSUITE_DIR/bsuite-handoffs/REGISTRY.md"; do
    [[ -f "$_cand" ]] && { registry="$_cand"; break; }
  done
  if [[ -z "$registry" ]]; then
    echo "{\"mode\": \"registry\", \"error\": \"REGISTRY.md not found in bsuite-handoffs (checked WORK_DIR and BSUITE_DIR)\"}"
    return
  fi

  local manifest="${MANIFEST_FILE:-}"
  if [[ -z "$manifest" || ! -f "$manifest" ]]; then
    for _cand in "$WORK_DIR/bhub/skills/skills-manifest.json" "$BSUITE_DIR/bhub/skills/skills-manifest.json"; do
      [[ -f "$_cand" ]] && { manifest="$_cand"; break; }
    done
  fi

  local repo_names=""
  for entry in "${REPOS[@]}"; do
    repo_names="$repo_names ${entry%%:*}"
  done

  python3 - "$registry" "${manifest:-}" "$repo_names" <<'REGISTRYPY'
import json, re, sys

registry_path, manifest_path, repo_names_str = sys.argv[1], sys.argv[2], sys.argv[3]
repo_names = [r for r in repo_names_str.split() if r]

with open(registry_path) as f:
    registry_text = f.read()

def missing_of(names, text):
    missing = []
    for n in names:
        if re.search(r'\|\s*' + re.escape(n) + r'\s*\|', text) or re.search(r'`' + re.escape(n) + r'`', text):
            continue
        missing.append(n)
    return missing

orphan_repos = missing_of(repo_names, registry_text)

orphan_skills = []
manifest_error = None
if manifest_path:
    try:
        with open(manifest_path) as f:
            manifest = json.load(f)
        skill_names = sorted(manifest.get('skills', {}).keys())
        orphan_skills = missing_of(skill_names, registry_text)
    except Exception as e:
        manifest_error = str(e)
else:
    manifest_error = "skills-manifest.json not found in WORK_DIR or BSUITE_DIR"

print(json.dumps({
    "mode": "registry",
    "registry_path": registry_path,
    "orphan_repos_no_row": orphan_repos,
    "orphan_skills_no_row": orphan_skills,
    "manifest_error": manifest_error,
}, indent=2))
REGISTRYPY
}

# --- Step 4: Lock file check ---
# In Cowork, the FUSE mount blocks `rm` from the Linux VM, so stale .git/index.lock
# files (left over from previous Cowork sessions that died mid-git-op) accumulate
# on the mount. They're irrelevant — bsync clones fresh to /tmp/ in Cowork mode and
# never touches the mounted .git. Only report locks <60s old (indicating a real
# live concurrent git op). On local Mac, report all locks since they actually
# block git ops there.
check_locks() {
  local locks
  if [[ "$ENV" == "cowork" ]]; then
    locks=$(find "$BSUITE_DIR" -name "index.lock" -path "*/.git/*" -mmin -1 2>/dev/null || true)
  else
    locks=$(find "$BSUITE_DIR" -name "index.lock" -path "*/.git/*" 2>/dev/null || true)
  fi
  if [[ -n "$locks" ]]; then
    printf '"found": true, "files": %s' "$(json_escape "$locks")"
  else
    printf '"found": false, "files": ""'
  fi
}

# --- Pre-flight: scrub stale .git lock-file orphans (Mac-only) ---
# Cowork's FUSE mount can't unlink Mac-owned files, so previous sessions leave
# stale .git/index.lock (and orphan .lock.bak/.lock.old/etc. variants) behind.
# Scrub anything >5 min old — well past any real concurrent git op (which
# completes in seconds for these tiny repos).
clean_stale_locks() {
  if [[ "$ENV" == "local" ]]; then
    local cleaned
    cleaned=$(find "$BSUITE_DIR" -path "*/.git/*" -name "*.lock*" -type f -mmin +5 2>/dev/null | wc -l | xargs)
    find "$BSUITE_DIR" -path "*/.git/*" -name "*.lock*" -type f -mmin +5 -delete 2>/dev/null || true
    [[ "$cleaned" -gt 0 ]] && log "Scrubbed $cleaned stale lock orphan(s)"
  fi
}

# --- Mount sync (Cowork-only) ---
# After Cowork pushes new commits to GitHub, the mounted .git directory on the
# user's Mac stays at the OLD HEAD, while the working tree (which Cowork edited)
# matches the NEW HEAD. Result: `git status` on Mac shows tracked files as
# "modified", and `git pull` fails with "your local changes would be overwritten".
#
# Fix: after pushing, fast-forward the mount's local main ref + index to match
# origin/main. We can't `git pull` on the mount (FUSE blocks unlink), but we CAN:
#   1. `git fetch` (writes objects, no unlink needed)
#   2. echo new SHA into .git/refs/heads/main (file write, no unlink)
#   3. `git read-tree HEAD` (writes index, no working-tree touch)
# For working-tree files that drifted (rare), we overwrite via `git show HEAD:f >f`
# (write+truncate works on FUSE; rm doesn't).
#
# v2.7: Parallelized with cap=8. Was sequential — on a slow connection each
# `git fetch` takes 3-5s, so 19 repos = 60-95s wall time before clones even start.
# Now all in-scope fetches fire concurrently (capped to avoid GitHub limits).

# Sync one mounted repo. Designed to run in a background subshell.
# v2.11: sync_one_mount now records what it did. Every operation in here was
# silenced with 2>/dev/null and the caller logged "complete" unconditionally, so a
# failed fetch looked identical to a clean sync. Worse, the working-tree repair loop
# below OVERWRITES locally-modified tracked files from HEAD with no warning and no
# backup -- real, silent data loss for any uncommitted edit on the mount.
sync_one_mount() {
  local repo_dir="$1"
  local folder="${2:-$(basename "$repo_dir")}"
  [[ ! -d "$repo_dir/.git" ]] && return
  cd "$repo_dir" 2>/dev/null || { echo "unreadable:$folder:" >> "$SYNC_ISSUES_FILE" 2>/dev/null; return; }

  [[ -f .git/index.lock ]] && mv .git/index.lock ".git/index.lock.cwk_$$" 2>/dev/null

  local branch="main"
  git show-ref --verify --quiet refs/remotes/origin/main 2>/dev/null || branch="master"

  git fetch origin "$branch" --quiet 2>/dev/null

  local new_sha cur_sha
  new_sha=$(git rev-parse "origin/$branch" 2>/dev/null)
  cur_sha=$(git rev-parse HEAD 2>/dev/null)
  if [[ -z "$new_sha" ]]; then
    echo "fetch-failed:$folder:" >> "$SYNC_ISSUES_FILE" 2>/dev/null
    return
  fi

  # v2.19: if the mount's main is AHEAD of origin (a commit made from Cowork that was
  # never pushed), rewriting the ref would orphan that commit and the overwrite loop
  # below would then clobber its files. Leave the repo alone and report it; the Mac
  # hourly run (auto_commit_and_push) is what pushes it.
  local ahead_n
  ahead_n=$(git rev-list --count "origin/$branch..HEAD" 2>/dev/null || echo 0)
  if [[ "${ahead_n:-0}" -gt 0 ]]; then
    echo "unpushed-commits:$folder:$ahead_n" >> "$SYNC_ISSUES_FILE" 2>/dev/null
    return
  fi

  if [[ "$cur_sha" != "$new_sha" ]]; then
    echo "$new_sha" > ".git/refs/heads/$branch"
  fi

  [[ -f .git/index.lock ]] && mv .git/index.lock ".git/index.lock.cwk2_$$" 2>/dev/null
  git read-tree HEAD 2>/dev/null

  # v2.22.1: read git status as NUL-delimited records (-z). Plain --porcelain wraps any path
  # containing a space in literal double quotes, so the cp/git-show below ran against a
  # path that does not exist: backups came out as empty files and restores landed in
  # directories literally named "archive. -z never quotes.
  while IFS= read -r -d '' line; do
    [[ -z "$line" ]] && continue
    local code="${line:0:2}"
    local file="${line:3}"
    case "$code" in
      "??"|"!!") continue ;;
      " M"|"M "|" D"|"D ")
        # Back the file up before clobbering it, and say so. Previously this
        # silently destroyed uncommitted edits.
        mkdir -p "$(dirname "$file")" 2>/dev/null
        if [[ -f "$file" ]]; then
          mkdir -p "$repo_dir/.bsync-overwritten" 2>/dev/null
          cp -f "$file" "$repo_dir/.bsync-overwritten/$(echo "$file" | tr '/' '_')" 2>/dev/null
        fi
        git show "HEAD:$file" > "$file" 2>/dev/null
        echo "overwrote-local-edit:$folder:$file" >> "$SYNC_ISSUES_FILE" 2>/dev/null
        ;;
    esac
  done < <(git status --porcelain -z 2>/dev/null)
}

sync_mount_to_origin() {
  [[ "$ENV" != "cowork" ]] && return
  # Scoped runs sync only in-scope repos on the mount (bhub always included
  # so newly-pushed skill bundles + bsync.sh land on the mount immediately,
  # and install-link computer:// paths point to current bundles).
  #
  # v2.18: count what is actually THERE. sync_one_mount returns silently when a
  # repo has no .git, so before this the absence of every repo was indistinguishable
  # from a clean run. "no issues" must mean "checked things and they were fine",
  # never "found nothing to check".
  local MAX_PARALLEL=8
  local pids=()
  MOUNT_PRESENT=0
  MOUNT_MISSING=0
  MOUNT_MISSING_LIST=""
  MOUNT_EMPTY=false

  for entry in "${REPOS[@]}"; do
    local folder="${entry%%:*}"
    is_app_in_scope "$folder" || continue
    local repo_dir="$(repo_dir_for "$entry")"
    if [[ ! -d "$repo_dir/.git" ]]; then
      MOUNT_MISSING=$((MOUNT_MISSING + 1))
      MOUNT_MISSING_LIST="$MOUNT_MISSING_LIST $folder"
      continue
    fi
    MOUNT_PRESENT=$((MOUNT_PRESENT + 1))
    sync_one_mount "$repo_dir" "$folder" &
    pids+=($!)
    if [[ ${#pids[@]} -ge $MAX_PARALLEL ]]; then
      wait "${pids[0]}" 2>/dev/null || true
      pids=("${pids[@]:1}")
    fi
  done
  for pid in "${pids[@]}"; do
    wait "$pid" 2>/dev/null || true
  done
  MOUNT_MISSING_LIST="${MOUNT_MISSING_LIST# }"

  if [[ $MOUNT_PRESENT -eq 0 ]]; then
    MOUNT_EMPTY=true
    log "sync_mount: FATAL - 0 of $MOUNT_MISSING in-scope repos present at $BSUITE_DIR (empty or wrong mount)"
    echo "bsync: FATAL - the mount at $BSUITE_DIR contains NONE of the $MOUNT_MISSING expected repos." >&2
    echo "bsync: This is an empty or wrong folder, not a clean sync. Connect ~/Developer/B-Suite." >&2
    return
  fi

  if [[ $MOUNT_MISSING -gt 0 ]]; then
    log "sync_mount: $MOUNT_PRESENT present, $MOUNT_MISSING missing on mount:$MOUNT_MISSING_LIST"
    echo "bsync: WARNING - $MOUNT_MISSING in-scope repo(s) absent from the mount: $MOUNT_MISSING_LIST" >&2
  fi

  if [[ -s "$SYNC_ISSUES_FILE" ]]; then
    log "sync_mount: $(wc -l < "$SYNC_ISSUES_FILE" | xargs) issue(s) - see health block"
  else
    log "sync_mount: parallel complete, no issues ($MOUNT_PRESENT repos verified)"
  fi
}

# --- Health summary (v2.11) ---
# Every check above can fail quietly. This block is the single place a human (or
# Claude) can look to answer "did this run actually verify anything?". Three separate
# incidents in one day all had the same shape: a check failed, the failure was
# swallowed, and the run reported success.
emit_health() {
  local frag_dir="$WORK_DIR/pull-fragments"
  local failed_repos=""
  if [[ -d "$frag_dir" ]]; then
    failed_repos=$(grep -ho '"repo": "[^"]*", "github": "[^"]*", "status": "\(failed\|clone_failed\|skipped_unsafe\)"' "$frag_dir"/*.json 2>/dev/null \
      | sed -E 's/"repo": "([^"]*)".*/\1/' | tr '\n' ' ')
    failed_repos="${failed_repos% }"
  fi
  local fetch_fail overwritten unreadable
  fetch_fail=$(grep '^fetch-failed:' "$SYNC_ISSUES_FILE" 2>/dev/null | cut -d: -f2 | sort -u | tr '\n' ' ')
  overwritten=$(grep '^overwrote-local-edit:' "$SYNC_ISSUES_FILE" 2>/dev/null | cut -d: -f2- | tr '\n' '|')
  unreadable=$(grep '^unreadable:' "$SYNC_ISSUES_FILE" 2>/dev/null | cut -d: -f2 | sort -u | tr '\n' ' ')
  local unpushed
  unpushed=$(grep '^unpushed-commits:' "$SYNC_ISSUES_FILE" 2>/dev/null | cut -d: -f2- | tr '\n' ' ')

  local skipped="[]"
  [[ "$MODE" == "--status" ]] && skipped='["handoffs","skills"]'

  local ok="true"
  [[ -n "$failed_repos" || -n "$fetch_fail" || -n "$unreadable" ]] && ok="false"
  [[ "$CRED_TOKEN_OK" == "false" || -n "$CRED_EMBEDDED" ]] && ok="false"

  printf '  "health": {\n'
  printf '    "ok": %s,\n' "$ok"
  printf '    "token_accepted_by_github": %s,\n' "$(json_escape "$CRED_TOKEN_OK")"
  printf '    "repos_with_stale_embedded_credential": %s,\n' "$(json_escape "${CRED_EMBEDDED% }")"
  printf '    "repos_failed_to_sync": %s,\n' "$(json_escape "$failed_repos")"
  printf '    "mount_fetch_failures": %s,\n' "$(json_escape "${fetch_fail% }")"
  printf '    "mount_overwrote_local_edits": %s,\n' "$(json_escape "${overwritten%|}")"
  printf '    "repos_unreadable": %s,\n' "$(json_escape "${unreadable% }")"
  printf '    "mount_unpushed_commits": %s,\n' "$(json_escape "${unpushed% }")"
  printf '    "checks_skipped": %s\n' "$skipped"
  printf '  }\n'
}

# --- Step 0c: Claude Code user instructions (v2.21) ---
# Every Claude Code session reads ~/.claude/CLAUDE.md. This keeps that file importing
# bhub/WRITING-TO-BRIAN.md, the canonical writing rules, on whichever Mac bsync runs on.
# Local only: the Cowork sandbox has no ~/.claude of Brian's. Idempotent: if the import
# line is already present nothing is written; if a CLAUDE.md exists without it, the line
# is appended rather than the file replaced.
ensure_claude_md() {
  [[ "$ENV" == "local" ]] || return 0
  local spec="$BSUITE_DIR/bhub/HOUSE-STYLE.md"
  local target="$HOME/.claude/CLAUDE.md"
  local tilde="~"   # a literal tilde; bare ~ in the replacement would expand to $HOME
  local import_line="@${BSUITE_DIR/#$HOME/$tilde}/bhub/HOUSE-STYLE.md"
  local old_line="@${BSUITE_DIR/#$HOME/$tilde}/bhub/WRITING-TO-BRIAN.md"
  if [[ ! -f "$spec" ]]; then
    log "ensure_claude_md: $spec not found, skipped"
    return 0
  fi
  mkdir -p "$HOME/.claude"
  # v2.22: WRITING-TO-BRIAN.md became HOUSE-STYLE.md on Oct 29 2026. Drop the old import (and the
  # two-line header bsync 2.21 wrote above it) so the rules are not loaded twice.
  if [[ -f "$target" ]] && grep -qF -- "$old_line" "$target"; then
    python3 - "$target" "$old_line" <<'PY'
import sys, re
p, old = sys.argv[1], sys.argv[2]
t = open(p).read()
t = t.replace("The writing rules below apply to every message written to Brian, on every project. The canonical file lives in the bhub repo and is kept current by bsync; edit it there, never here.\n", "")
t = t.replace(old + "\n", "")
t = re.sub(r"\n{3,}", "\n\n", t)
open(p, "w").write(t)
PY
    log "ensure_claude_md: removed the WRITING-TO-BRIAN import from $target"
  fi
  if [[ -f "$target" ]] && grep -qF -- "$import_line" "$target"; then
    return 0
  fi
  if [[ -f "$target" ]]; then
    printf '\n# B-Suite house style (kept current by bsync; edit it in the bhub repo, never here)\n%s\n' "$import_line" >> "$target"
    log "ensure_claude_md: appended import line to existing $target"
  else
    {
      echo "# Brian's standing instructions for Claude Code"
      echo ""
      echo "# B-Suite house style (kept current by bsync; edit it in the bhub repo, never here)"
      echo "$import_line"
    } > "$target"
    log "ensure_claude_md: created $target"
  fi
}

# v2.22: the house-style checks (reply check, save-and-send check, session-start updater) are
# installed by bhub/install-house-style.sh, which is idempotent. Run it when any piece is missing.
ensure_house_style_checks() {
  [[ "$ENV" == "local" ]] || return 0
  local inst="$BSUITE_DIR/bhub/install-house-style.sh"
  [[ -f "$inst" ]] || return 0
  if [[ -f "$HOME/.claude/writing-check/send-check.py" && -f "$HOME/.claude/house-style/update.sh" ]] \
     && grep -qF 'send-check.py' "$HOME/.claude/settings.json" 2>/dev/null; then
    return 0
  fi
  if bash "$inst" >> "$LOG_FILE" 2>&1; then log "ensure_house_style_checks: installed"; else log "ensure_house_style_checks: install failed, see log"; fi
}

# v2.25: see writing-check/upload-log.sh. Local Macs only.
upload_writing_log() {
  [[ "$ENV" == "local" ]] || return 0
  local up="$BSUITE_DIR/bhub/writing-check/upload-log.sh"
  [[ -f "$up" ]] || return 0
  BSUITE_DIR="$BSUITE_DIR" bash "$up" >> "$LOG_FILE" 2>&1 || log "upload_writing_log: failed, see above"
}

# --- Main ---
log "bsync v2.25 started (mode: $MODE, apps: ${APPS:-all}, env: $ENV)"
SYNC_ISSUES_FILE="$WORK_DIR/sync-issues.txt"
: > "$SYNC_ISSUES_FILE" 2>/dev/null || true
setup_git
preflight_credentials
clean_stale_locks
ensure_claude_md
ensure_house_style_checks

# A rejected token or a stale embedded credential makes every later "ok" meaningless.
# Say it loudly on stderr up front rather than letting it surface as N confusing
# per-repo failures (or, worse, as nothing at all).
if [[ "$CRED_TOKEN_OK" == "false" ]]; then
  echo "bsync: WARNING - the PAT in $TOKEN_FILE was rejected by GitHub. Rotate it: echo NEW_PAT > $TOKEN_FILE" >&2
fi
if [[ -n "$CRED_EMBEDDED" ]]; then
  echo "bsync: WARNING - stale credential baked into origin URL for:$CRED_EMBEDDED (these bypass .git-token and will never sync)" >&2
fi

if [[ "$MODE" == "--registry" ]]; then
  check_registry
  exit 0
fi

if [[ "$MODE" == "--sync-mount" ]]; then
  sync_mount_to_origin
  if [[ "$MOUNT_EMPTY" == "true" ]]; then
    log "sync-mount FAILED - empty mount"
    printf '{"mode": "sync-mount", "status": "failed", "reason": "empty_mount", "bsuite_path": "%s", "repos_present": 0, "repos_missing": %s}\n' \
      "$BSUITE_DIR" "$MOUNT_MISSING"
    exit 1
  fi
  log "sync-mount complete ($MOUNT_PRESENT repos verified, $MOUNT_MISSING missing)"
  printf '{"mode": "sync-mount", "status": "complete", "repos_present": %s, "repos_missing": %s, "missing": "%s"}\n' \
    "$MOUNT_PRESENT" "$MOUNT_MISSING" "$MOUNT_MISSING_LIST"
  exit 0
fi

if [[ "$MODE" == "--pull-only" ]]; then
  # v2.9: capture per-repo results instead of discarding them. Previously this was
  # `pull_repos > /dev/null`, which swallowed every per-repo failure and printed
  # "complete" unconditionally. A repo whose origin URL carried an expired PAT would
  # fail `git fetch` every hour, silently, forever — tnb-website drifted 53 commits
  # behind that way over ~8 weeks while the log claimed success. Now: any failed repo
  # is named on stderr (so it lands in .bsync-stderr.log) and the exit code is non-zero
  # (so launchd records the failure).
  _pull_json="$(pull_repos)"
  upload_writing_log
  _failed="$(printf '%s' "$_pull_json" \
    | grep -oE '"repo": "[^"]+", "github": "[^"]+", "status": "(failed|clone_failed|skipped_unsafe)"' \
    | grep -oE '^"repo": "[^"]+"' | cut -d'"' -f4 | tr '\n' ' ')"
  if [[ -n "$_failed" || "$CRED_TOKEN_OK" == "false" || -n "$CRED_EMBEDDED" ]]; then
    # v2.13: `| tee /dev/stderr` printed the whole line twice on a terminal, and the
    # JSON only carried "failed", which is empty when the trigger was a credential
    # problem rather than a repo failure — so a real degradation read as an empty one.
    # Human line to stderr once, machine line to stdout once, with the actual reason.
    _reason=""
    [[ -n "$_failed" ]] && _reason="repos_failed=${_failed% }"
    [[ "$CRED_TOKEN_OK" == "false" ]] && _reason="${_reason:+$_reason; }token_rejected_by_github"
    [[ -n "$CRED_EMBEDDED" ]] && _reason="${_reason:+$_reason; }stale_embedded_credential=${CRED_EMBEDDED% }"
    log "bsync pull-only DEGRADED — $_reason"
    echo "bsync: pull-only DEGRADED — $_reason" >&2
    printf '{"mode": "pull-only", "status": "degraded", "reason": %s, "failed": %s}\n' \
      "$(json_escape "$_reason")" "$(json_escape "${_failed% }")"
    exit 1
  fi
  log "bsync pull-only complete"
  echo '{"mode": "pull-only", "status": "complete"}'
  exit 0
fi

# In Cowork mode, auto-sync the mount at session start so any drift from prior
# sessions is healed before we do anything else.
sync_mount_to_origin

# Output structured JSON report
cat <<HEADER
{
  "bsync_version": "2.25",
  "timestamp": "$(date -u '+%Y-%m-%dT%H:%M:%SZ')",
  "environment": "$ENV",
  "bsuite_path": "$BSUITE_DIR",
  "mount": {
    "repos_present": $MOUNT_PRESENT,
    "repos_missing": $MOUNT_MISSING,
    "missing": "$MOUNT_MISSING_LIST",
    "empty": $MOUNT_EMPTY
  },
  "locks": {
    $(check_locks)
  },
  "repos": [
HEADER

pull_repos

echo ""
echo "  ],"

if [[ "$MODE" != "--status" ]]; then
  echo '  "handoffs": ['
  check_handoffs
  echo ""
  echo "  ],"
  echo '  "skills": ['
  check_skills
  echo ""
  echo "  ]"
else
  echo '  "handoffs": [],'
  echo '  "skills": []'
fi

echo "  ,"
emit_health
echo "}"

log "bsync v2 complete"

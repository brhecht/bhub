#!/usr/bin/env python3
"""Weekly review: failing-sentence rate over the trailing 14 days, against Brian's own rates
from the Oct 2026 audit. Usage: review.py [days] [--log PATH ...]   (default 14 days, the local log).
Pass --log paths to read uploaded logs; the report then has a line for each Mac. The Sunday
cloud task passes every file in bsuite-handoffs/writing-check-logs. Prints markdown."""
import json, os, sys, datetime, collections
BASE = os.path.join(os.path.expanduser('~'), '.claude', 'writing-check')
args = sys.argv[1:]
logs = []
days = 14
i = 0
while i < len(args):
    if args[i] == '--log' and i + 1 < len(args): logs.append(args[i + 1]); i += 2
    elif args[i].isdigit(): days = int(args[i]); i += 1
    else: i += 1
named = bool(logs)
if not logs: logs = [os.path.join(BASE, 'log.jsonl')]
since = datetime.datetime.now() - datetime.timedelta(days=days)
recs = []; newest = {}
for path in logs:
    if not os.path.exists(path): continue
    for line in open(path):
        try: d = json.loads(line)
        except Exception: continue
        d['_log'] = os.path.splitext(os.path.basename(path))[0]
        newest[d['_log']] = max(newest.get(d['_log'], ''), d['ts'])
        if datetime.datetime.fromisoformat(d['ts']) >= since: recs.append(d)
auto = [r for r in recs if not r.get('manual')]; manual = [r for r in recs if r.get('manual')]
prose = sum(r['prose'] for r in auto); fail = sum(r['prose_fail'] for r in auto)
kinds = collections.Counter(it['kind'] for r in auto for it in r['items'] if it['ctx'] == 'prose')
surfaces = collections.Counter(r.get('surface', 'code') for r in auto)
today = datetime.date.today().isoformat()
print(f"## Writing check, {today}, trailing {days} days\n")
if not auto:
    print("No replies were logged in this window. Either no Claude Code sessions ran on this Mac, or the hook is not firing (check ~/.claude/settings.json and ~/.claude/writing-check/errors.log)."); sys.exit()
rate = 100 * fail / prose if prose else 0
clean = sum(1 for r in auto if r['prose_fail'] == 0)
print(f"Replies checked: {len(auto)}. Prose sentences: {prose}. Failing: {fail} ({rate:.1f}%). Replies with no failure: {clean} of {len(auto)}.")
if named:
    print("By Mac:")
    for name in sorted(newest):
        rs = [r for r in auto if r['_log'] == name]
        p = sum(r['prose'] for r in rs); f = sum(r['prose_fail'] for r in rs)
        print(f"- {name}: {len(rs)} replies" + (f", {100 * f / p:.1f}% failing" if p else "") + f", newest entry {newest[name][:10]}")
if len(surfaces) > 1: print("By surface: " + ", ".join(f"{k} {n}" for k, n in surfaces.most_common()) + ".")
print("Brian's own rates from the Oct 24 2026 audit, for comparison: dropped subject 1.7%, demonstrative opener 1.7%, not-tail 0.6%, about 4% combined. Claude's baseline before the rules: about 25% combined.\n")
print("Failures by kind:")
for k, n in kinds.most_common(): print(f"- {k}: {n}")
worst = sorted((it['s'] for r in auto for it in r['items'] if it['ctx'] == 'prose'), key=len)[:5]
print("\nFive failing sentences, shortest first:")
for s in worst: print(f"- {s}")
if manual:
    print(f"\nSentences Brian flagged by hand ({len(manual)}):")
    for r in manual:
        for it in r['items']: print(f"- [{r['surface']}] {it['s']}" + (f"  ({it['note']})" if it.get('note') else ''))
print("\nIf the combined rate is above 8% for two reviews in a row, turn on blocking for long replies (BRIAN_WRITING_BLOCK=1 in the hook command) or revisit the principle in HOUSE-STYLE.md.")

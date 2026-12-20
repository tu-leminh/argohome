# ULCX hit-and-runs from Clean: download rights disabled

Date: 2026-12-14 to 2026-12-21

## What broke
ULCX (upload.cx) disabled downloading on the account; every announce answered
"Your downloading privileges have been disabled". New ULCX torrents sat at 0%.

## Root cause
q3's qui rule Clean deleted 69 ULCX torrents on 12-14 and 12-15, each with its
whole cross-seed group, once they had seeded 10 days. ULCX counts that as a
hit-and-run when its required seed time is longer, and tier 1 only meant
"deleted last", not "kept".

## Fix
- Clean no longer deletes tier 1; when only tier 1 is left, rules "Space hold"
  and "Space ok" slow downloads instead (decision 0004).
- The deleted releases were downloaded again from other trackers where an
  identical copy (same size) existed; qui's completion cross-seed then added
  the ULCX torrents back as hardlinks. Releases that only exist on ULCX can't
  be restored while downloads are disabled.

## Lessons
- A cleanup rule must know each tracker's seed-time rules before it deletes;
  "lowest priority" is not "protected".
- Bulk searching through Prowlarr hits per-indexer query limits (429); pace
  searches and retry the indexers that missed.

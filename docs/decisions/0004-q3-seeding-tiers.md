# 0004. q3 runs near full; trackers ranked by tier; categories = who added it

Date: 2026-12-08 · Status: accepted · Supersedes: 0002's category names

## Context
q3 holds ~9.4 TB of unique data and is meant to keep growing to the pool's
capacity (~11 TB) while it keeps downloading. Cleanup was a `Deletable` tag
(seeding > 10 days, spread over cross-seed groups) and a qui rule deleting at
300 GiB free, ranked by hard-coded ULCX/RFX scores, so ULCX content was only
ranked later, never kept. Categories and tags said little: `Original` meant
"not an *arr", 938 cross-seeds had no category, and tags mixed trackers with
leftovers. qui's settings live in its database, not in git; this record is
their reference.

## Decision
- **Tracker tier is in the tracker's display name** (qui tracker
  customizations), which "Tag tracker" turns into the tag: `t1:ULCX`,
  `t2:RFX`, `t3:<other>`, `t3:public`. A new or re-ranked tracker is one rename;
  no rule names a tracker.
- **Group tier tag** (qui rule "Tier", full sync): `tier:1` if any torrent in
  the cross-seed group has a `t1:` tag, else `tier:2` for `t2:`, else `tier:3`.
- **Clean** (q3, every 5 min): at ≤ 500 GB free, delete torrents seeding
  ≥ 10 days (public ≥ 30 min) with their cross-seeds and files, lowest score
  first. Score: `t1:` in the group +1,000,000, `t2:` +10,000, +1 per torrent in
  the group, public −10,000,000, size breaks ties. So tier 3 goes first, tier 2
  only when no tier 3 is eligible, tier 1 last, and fewer cross-seeds first.
  Later factors (seeding time, upload) are extra score terms kept below the
  tier steps.
- **Categories = who added it**: `radarr`, `sonarr`, `autobrr`, `manual`, each
  with a `.cross` twin for qui's cross-seeds (the *arrs never see those).
  `tv` becomes `sonarr`; `Original` and uncategorized cross-seeds become
  `manual` / `manual.cross`. Every category uses the default save path.
- Automatic Torrent Management stays off: category means owner, not location.
- Rejected: a qui-managed SSD folder (qui sees only whole-pool free space, so
  sizing it needs manual tuning; nix decision 0007 lets spill settle on the
  SSDs instead); a CronJob mover; tier tags that name trackers.

## Consequences
- Alerts: pool raw free < 500 GB for 30 min (Clean isn't keeping up), SSDs
  < 100 GB free (/var at risk).
- Older autobrr races that were filed under `Original` now show as `manual`.

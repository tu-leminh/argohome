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
- **Tracker tags** stay the plain display names from "Tag tracker" (`ULCX`,
  `RFX`, `SP`, …): qui's by-tracker hardlink folders (`/data/downloads/<name>`)
  use the same names, so tier prefixes in them would split those folders.
- **Group tier tags** (one per group since 2026-12-20): qui rules "Tier 1/2/3"
  (full sync, every 15 min) tag every torrent with the best tier in its
  cross-seed group: `tier:1` if the group has a `ULCX` torrent, else `tier:2`
  if it has an `RFX` one, else `tier:3`. Tier 2 and 3 test the group's tier
  tags (`tier:2` = `RFX` and no `tier:1`; `tier:3` = no `tier:1` or
  `tier:2`), so each tracker is named once, in its own tier's rule, and adding
  one edits only that rule. They read the tags of the previous run, so a new
  group settles within two runs; Clean waits 10 days anyway. Earlier a group
  could carry both `tier:1` and `tier:2`, which took two extra score terms
  and named each tier 1 tracker in two rules.
- **Clean** (q3, every 5 min): at ≤ 700 GiB free, delete tier 2 and tier 3
  torrents seeding ≥ 10 days (public ≥ 30 min) with their cross-seeds and
  files, lowest score first. Score: `tier:2` +10,000, public −10,000,000,
  +1 for each cross-seed group size step from 2 to 10 (`GROUP_SIZE`, grouped
  by `release_item`; qui ignores it as a multiplier), +100 for `earned`, and
  −size × 1e-12 so larger goes first among equals. So tier 3 goes first,
  tier 2 only when no tier 3 is eligible; within a tier, paid-off groups go
  last, then fewer cross-seeds first. Later factors (seeding time) are extra
  score terms kept below the tier steps.
- **Tier 1 is never deleted; downloads slow down instead** (2026-12-21):
  Clean deleting 69 ULCX torrents at 10 days on 12-14/15 cost hit-and-runs
  and ULCX download rights. When only tier 1 is left, free space falls below
  Clean's line; rule "Space hold" then limits each unfinished torrent to
  256 KiB/s at ≤ 650 GiB free, and "Space ok" lifts the limit (0) above
  700 GiB, once Clean has tier 2 or 3 to delete again. The gap between the
  two keeps the limit from flapping; qui never reverts a limit by itself.
- **Upload credit across cross-seeds** (2026-12-10): Clean deletes a whole
  cross-seed group when any one copy is picked, but upload is counted per
  copy, so a quiet copy would take a busy sibling with it. Rule "Earned"
  (full sync, every 15 min) tags a torrent `earned` when it has paid off its
  space (uploaded ≥ its size), or when `CROSS_SEED_TAGS` (own and cross-seed
  tags) already has `earned`; each run spreads it one hop. qui's "include
  cross-seeds" tag option doesn't work here: it groups by identical content
  path, and the by-tracker hardlinks never share one. Upload only grows, so
  the tag never needs removing. Rejected: a per-GB offset (size − uploaded)
  with half/full tags, tried the same day (two rules and four score terms for
  a factor where 1.91 TB of candidates had uploaded 0.07 TB); delete
  `atomic: all` (only with keep-files mode); an "active in the last N days"
  tag (last activity counts any transfer; 7–14 days protect nearly every
  candidate); a CronJob measuring upload per week.
- **Categories = who added it**: `radarr`, `sonarr`, `autobrr`, `manual`, each
  with a `.cross` twin for qui's cross-seeds (the *arrs never see those).
  `tv` becomes `sonarr`; `Original` and uncategorized cross-seeds become
  `manual` / `manual.cross`. Every category uses the default save path.
- Automatic Torrent Management stays off: category means owner, not location.
- qui makes cross-seeds as hardlinks, with its piece-boundary safety check on,
  so a cross-seed whose pieces span differing files is skipped instead of
  writing into another torrent's file. Reflinks were tried (2026-12-08) and
  rejected: with checksummed extents capped at 64 KiB, each reflinked TB adds
  ~5 GB of metadata, stored twice on the SSDs, and converting ~4.7 TB wrote
  ~230 GB to the SSDs in an hour. About 2,300 cross-seed files converted then
  stay reflinks; converting them back would cost the same again.
- Rejected: a qui-managed SSD folder (qui sees only whole-pool free space, so
  sizing it needs manual tuning; nix decision 0008 lets spill settle on the
  SSDs instead); a CronJob mover; tier tags that name trackers; tier prefixes
  in tracker display names (they rename the by-tracker folders).

## Consequences
- Alerts: pool raw free < 500 GB for 30 min (Clean isn't keeping up, or
  only tier 1 is left and downloads are held), SSDs
  < 100 GB free (/var at risk).
- Older autobrr races that were filed under `Original` now show as `manual`.

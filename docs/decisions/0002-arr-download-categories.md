# 0002. One qBittorrent category per *arr; cross-seeds and races apart

Date: 2026-12-02 · Status: category names superseded by 0004

## Context
Sonarr and Radarr both sent to q3 with category `Original`, which autobrr and
qui's cross-seed also used. Each *arr watches its whole category, so Sonarr's
queue held 73 movies and Radarr's 12 episodes, all "title mismatch": queue
warnings and a duplicate "manual interaction required" ntfy message each.

## Decision
The usual layout (TRaSH Guides), set in each app, not in git:
- Sonarr → category `tv`, Radarr → `radarr`, one qBittorrent (q3); every
  category uses the default save path under `/data/downloads`, so imports stay
  hardlinks on the same mount.
- autobrr races keep `Original`, which no *arr watches.
- qui cross-seed adds the `.cross` suffix (`radarr.cross`, `tv.cross`), so
  cross-seeds never show up in an *arr queue.
- "Remove completed downloads" off in both: private trackers want seeding.

## Consequences
A new *arr (e.g. Lidarr) gets its own category. autobrr grabs are not imported
by the *arrs; send them through an *arr action instead if that's ever wanted.

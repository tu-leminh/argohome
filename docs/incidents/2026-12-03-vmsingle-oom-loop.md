# 2026-12-03: vmsingle OOM loop during parallel hash checks

Refs: argohome#70

## What happened
From 20:42 vmsingle was OOM-killed every ~5 minutes at its 1Gi limit and ended
in CrashLoopBackOff: no metrics stored and no alerts evaluated. Notifications
were UncleanShutdown and TooManyRestarts.

## Root cause
qui added 7 cross-seeds of the same two 60 GB releases between 20:40 and 20:44.
q3 had `max_active_checking_torrents=-1` (unlimited; the qBittorrent default
is 1), so it hash-checked all of them at once from tier3's HDDs: the 10T SAS
disk sat at 100% utilisation and IO pressure at ~90% "full".

vmsingle's data is on tier3 too. Every query slowed to ~20 s, vmalert's rules
piled up against the 16 concurrent-query slots, and memory grew past 1Gi.
Each restart made it worse: vmagent replayed its backlog while vmalert re-ran
every rule at once.

## Fix
- q3's `max_active_checking_torrents` set to 1 through the API, like q1 and q2
  (a qBittorrent setting, not in git).
- vmsingle's memory limit raised to 2Gi (#70); it peaked at ~1.2Gi under the
  same load.

## Lessons
Anything bulk on tier3 (rechecks, cross-seed injections, imports) competes
with the metrics store for the same disks. If this repeats, moving vmsingle's
data off tier3 is the structural fix.

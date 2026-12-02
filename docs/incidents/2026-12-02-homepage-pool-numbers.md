# 2026-12-02: Homepage showed wrong pool numbers

Refs: argohome#65

## What happened
"Disk free" showed 2.0 TiB on a pool with ~9 TiB unused; Pool redundancy
accounted for only ~225 GiB of 3.3 TiB used; the WD Blue SSD's Pending tile was
blank.

## Root cause
`node_filesystem_avail_bytes` on bcachefs is divided by the default 2 replicas,
but tier3 keeps 1 copy. The redundancy widget only summed 2+ replica and EC
data. The WD Blue SSD has no Current_Pending_Sector attribute.

## Fix
Raw free space (`node_filesystem_free_bytes`), a "1 copy" row, and `or
vector(0)` on the ATA health rows.

## Lessons
Check dashboard numbers against `bcachefs fs usage` after storage layout
changes.

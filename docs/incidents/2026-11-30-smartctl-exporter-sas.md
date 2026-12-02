# 2026-11-30: smartctl_exporter fails on the SAS drive

Refs: argohome#60

## What happened
After the 10T SAS drive was attached, smartctl_exporter answered HTTP 500 and
SMART metrics for every disk disappeared.

## Root cause
A bug in v0.15.0: for SAS disks it emits `verify_*` metrics it never
registered, which fails the whole scrape.

## Fix
Pinned the image to v0.14.0 in `apps/infra/monitoring/values.yaml`.

## Lessons
One odd disk can blind the exporter for all disks. Unpin once a release fixes
SAS; check with a scrape that still includes the SAS disk.

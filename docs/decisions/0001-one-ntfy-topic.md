# 0001. One ntfy topic for every notification

Date: 2026-12-01 · Status: superseded by 0005 · Refs: argohome#62, nix#37

## Context
Notifications were split over several topics, and alerts were verbose. Access
to the self-hosted ntfy had to be reset anyway.

## Decision
- One topic, `homelab`, which the phone app subscribes to directly on the
  self-hosted server. Senders: Alertmanager, the *arr apps, Seerr, Bazarr,
  backups, host disk hot-plug notices.
- Each sender sets its priority (critical alerts 5, warnings 4, resolved and
  routine 2), so importance comes from priority, not from separate topics.
- Short messages: a 1-3 word title, a clean one-line body per item.
  Alertmanager goes through an ntfy template (`apps/infra/ntfy/files/alert.yml`).

## Consequences
Keep new senders on `homelab` with a sensible priority instead of adding
topics. Read the feed with `scripts/notifications.sh`.

# 0005. Discord channels for notifications

Date: 2026-12-29 · Status: accepted

## Context
Self-hosted `ntfy` kept everything in one topic (`homelab`) with per-message
priority, but required maintaining another service, PVC, LoadBalancer IP,
ingress routes, Tailscale proxy, web push keys, and a dedicated mobile app.
Moving to Discord removes the self-hosted notification stack while keeping
agent read access via a scoped bot token.

## Decision
- One private Discord server split into three channels, since Discord sets
  mobile push behavior per channel rather than per message:
  - `#alerts` (All Messages): Alertmanager firing alerts (`warning`/`critical`)
    and host unclean-restart notices.
  - `#ops` (muted): daily R2 backup OK notices and host disk hot-plug events.
  - `#media` (muted): Sonarr, Radarr, Lidarr, Prowlarr, Seerr, and Bazarr.
- Each sender uses a write-only channel webhook stored in OpenBao
  (`secret/homelab/discord-webhook`, synced as `infra/discord-webhook`).
  Alertmanager uses its native `discord_configs` receiver.
- A private read-only bot (`secret/homelab/discord-reader`, synced as
  `infra/discord-reader`) backs `scripts/notifications.sh` for agents.
- The Homepage "Latest" tile is dropped (the live Alertmanager "Firing" tile
  remains).

## Consequences
- `apps/infra/ntfy`, its PV/PVC, Tailscale ingress, and `ntfy-*` OpenBao
  secrets are removed.
- Notifications depend on outbound WAN access and Discord availability, and
  event text leaves the LAN.
- `scripts/notifications.sh [since] [channels]` replaces the ntfy feed reader
  and merges `#alerts`, `#ops`, and `#media`.

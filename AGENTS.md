# AGENTS.md

Working notes for people and agents. What the stack is and how to operate it
lives in [README.md](README.md); its Operating Rules apply. The host (NixOS,
bcachefs pool, k3s) is the [nix](https://github.com/tu-leminh/nix) flake, with
its own AGENTS.md and docs.

## Project memory

- `AGENTS.md` (this file): how to work in this repo. Keep it short and current.
- `docs/decisions/NNNN-title.md`: one file per decision that spans apps or was
  debated: Context, Decision (and what was rejected), Consequences. Read the
  relevant ones before changing that area; don't reopen a settled decision
  without new facts. A change of mind gets a new record and marks the old one
  `Status: superseded by NNNN`.
- `docs/incidents/YYYY-MM-DD-title.md`: what broke, root cause, fix, lessons.
  Add one after any outage, data risk or misleading alert or dashboard.
- Host and storage matters go in the nix repo's `docs/`, cluster and apps here.
- The why of a single setting stays in a comment next to it; what changed stays
  in git history and PR text. Don't duplicate either.

## Rules

- This repo is public: no IP addresses, ports, exposure maps or secrets in
  files, issues or PRs. Secrets live in OpenBao (`apps/infra/secrets`).
- Changes go through a branch and a squash-merged PR; Argo CD syncs `main`.
  Check charts with `helm template apps/<category>/<app>` first.
- Notifications: private Discord server split into `#alerts`, `#ops`, and
  `#media` with per-channel webhooks and a read-only bot (decision 0005).

## Gotchas

- Homepage `customapi` URLs are not templated: PromQL in them must be
  URL-encoded by hand.
- On the bcachefs root, `df`'s available space (`node_filesystem_avail_bytes`)
  is divided by the default replica count; use `node_filesystem_free_bytes` for
  raw free space (incidents/2026-12-02-homepage-pool-numbers.md).
- smartctl_exporter is pinned to v0.14.0 (incidents/2026-11-30-smartctl-exporter-sas.md).

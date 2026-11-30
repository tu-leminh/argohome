#!/bin/sh
# Prints recent ntfy messages (apps/infra/ntfy), one per line:
#   <local time> [<topic>] <title>: <first line of the message>
# Usage: scripts/notifications.sh [since] [topics]
#   since   a duration (1h, 24h, 7d), a Unix time, or "all"; default 24h
#   topics  comma-separated; default alerts,backup
# Needs kubectl access to the cluster: it reads the read-only token from
# Secret infra/ntfy-reader and talks to the ntfy Service's LAN address.
set -eu
since=${1:-24h}
topics=${2:-alerts,backup}
token=$(kubectl -n infra get secret ntfy-reader -o jsonpath='{.data.token}' | base64 -d)
host=$(kubectl -n infra get svc ntfy -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
if command -v jq >/dev/null; then jq() { command jq "$@"; }; else jq() { nix run nixpkgs#jq -- "$@"; }; fi
curl -fsS -H "Authorization: Bearer $token" "http://$host/$topics/json?poll=1&since=$since" |
  jq -r 'select(.event == "message")
    | "\(.time | strflocaltime("%Y-%m-%d %H:%M")) [\(.topic)] \(.title // "-"): \(.message | split("\n")[0])"'

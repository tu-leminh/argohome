#!/bin/sh
# Prints recent Discord notification messages, one per line:
#   <local time> [#channel] <summary>
# Usage: scripts/notifications.sh [since] [channels]
#   since     a duration (30m, 1h, 24h, 7d), a Unix time, or "all"; default 24h
#   channels  comma-separated (alerts,ops,media); default alerts,ops,media
# Needs kubectl access to the cluster: reads the bot token and channel IDs
# from Secret infra/discord-reader.
set -eu
since=${1:-24h}
channels=${2:-alerts,ops,media}

get_secret() {
  kubectl -n infra get secret discord-reader -o "jsonpath={.data.$1}" | base64 -d
}

token=$(get_secret bot_token)
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

old_ifs=$IFS
IFS=,
for ch in $channels; do
  IFS=$old_ifs
  case "$ch" in
    alerts|ops|media) cid=$(get_secret "${ch}_channel_id") ;;
    *) echo "unknown channel: $ch (expected alerts, ops, or media)" >&2; exit 1 ;;
  esac
  curl -fsS -H "Authorization: Bot $token" \
    "https://discord.com/api/v10/channels/$cid/messages?limit=50" \
    > "$tmpdir/$ch.json"
done
IFS=$old_ifs

python3 - "$since" "$tmpdir" "$channels" <<'PY'
import datetime, json, os, sys

since_arg, tmpdir, channels = sys.argv[1], sys.argv[2], sys.argv[3].split(",")

now = datetime.datetime.now(datetime.timezone.utc).timestamp()
if since_arg == "all":
    cutoff = 0.0
elif since_arg.isdigit():
    cutoff = float(since_arg)
elif since_arg[:-1].isdigit() and since_arg[-1] in ("s", "m", "h", "d"):
    mult = {"s": 1, "m": 60, "h": 3600, "d": 86400}[since_arg[-1]]
    cutoff = now - int(since_arg[:-1]) * mult
else:
    sys.exit(f"invalid since value: {since_arg}")

rows = []
for ch in channels:
    path = os.path.join(tmpdir, f"{ch}.json")
    with open(path, encoding="utf-8") as f:
        msgs = json.load(f)
    for m in msgs:
        ts_raw = m.get("timestamp", "")
        if not ts_raw:
            continue
        dt = datetime.datetime.fromisoformat(ts_raw.replace("Z", "+00:00"))
        ts = dt.timestamp()
        if ts < cutoff:
            continue
        parts = []
        content = (m.get("content") or "").strip()
        if content:
            parts.append(content.splitlines()[0])
        elif m.get("embeds"):
            e = m["embeds"][0]
            title = (e.get("title") or "").strip()
            desc = (e.get("description") or "").strip()
            if title and desc:
                parts.append(f"{title}: {desc.splitlines()[0]}")
            elif title:
                parts.append(title)
            elif desc:
                parts.append(desc.splitlines()[0])
        summary = parts[0] if parts else "(empty)"
        local = dt.astimezone().strftime("%Y-%m-%d %H:%M")
        rows.append((ts, f"{local} [#{ch}] {summary}"))

for _, line in sorted(rows, key=lambda r: r[0]):
    print(line)
PY

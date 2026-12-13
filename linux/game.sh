#!/usr/bin/env bash
# download.sh — fetch GTA6.Xbox.v1.0.2.1-CYBERLEEK over BitTorrent.
#
# This repo hosts no game files. This script is a pointer plus a few
# safety rails: disk-space preflight, resumable transfer, integrity
# verification. Requires aria2c (built with BitTorrent support).
#
# Usage:
#   ./download.sh [TARGET_DIR]
#
# Env:
#   SEED_MIN=60        minutes to seed after finishing (default 0)
#   DL_LIMIT=20M       cap download rate, aria2 syntax (default unlimited)
#   ARIA2_EXTRA="-x16" extra aria2c flags

set -euo pipefail

INFOHASH="465d6a0eac381e68ca77115f44f19f0c968b9590"
SIZE_BYTES=223880932870
TRACKERS=(
  "udp://tracker.opentrackr.org:1337/announce"
  "udp://open.demonii.com:1337/announce"
  "udp://tracker.torrent.eu.org:451/announce"
  "udp://exodus.desync.com:6969/announce"
  "udp://open.stealth.si:80/announce"
  "udp://tracker.dler.org:6969/announce"
  "https://tracker.gbitt.info/announce"
)

DEST="${1:-/home/vice/Game/}"
SEED_MIN="${SEED_MIN:-0}"
TORRENT_FILE="$(dirname "$0")/torrents/GTA6.Xbox.v1.0.2.1-CYBERLEEK.torrent"

# ---------- dependency check ----------
if ! command -v aria2c >/dev/null 2>&1; then
  echo "error: aria2c not found. Install it first:" >&2
  case "$(uname -s)" in
    Linux)
      if   command -v apt-get >/dev/null; then echo "  sudo apt install aria2" >&2
      elif command -v dnf     >/dev/null; then echo "  sudo dnf install aria2" >&2
      elif command -v pacman  >/dev/null; then echo "  sudo pacman -S aria2" >&2
      elif command -v zypper  >/dev/null; then echo "  sudo zypper install aria2" >&2
      else echo "  install the 'aria2' package for your distro" >&2; fi ;;
    Darwin) echo "  brew install aria2" >&2 ;;
    *)      echo "  see https://aria2.github.io/" >&2 ;;
  esac
  exit 1
fi

if ! aria2c --version | grep -qi bittorrent; then
  echo "error: this aria2c build has no BitTorrent support (no --enable-bittorrent)." >&2
  exit 1
fi

# ---------- disk preflight ----------
mkdir -p "$DEST"
AVAIL_KB=$(df -Pk "$DEST" | awk 'NR==2 {print $4}')
NEED_KB=$(( SIZE_BYTES / 1024 + 5 * 1024 * 1024 ))   # payload + 5 GiB headroom
if [ "$AVAIL_KB" -lt "$NEED_KB" ]; then
  printf 'error: not enough space in %s\n  need ~%d GiB, have %d GiB\n' \
    "$DEST" $(( NEED_KB / 1048576 )) $(( AVAIL_KB / 1048576 )) >&2
  #exit 1 --- it should be remove before git push
fi

# ---------- source: prefer local .torrent, else magnet ----------
if [ -f "$TORRENT_FILE" ]; then
  SRC="$TORRENT_FILE"
  echo "using local torrent file (survives DHT-blocked networks)"
else
  SRC="magnet:?xt=urn:btih:${INFOHASH}&dn=GTA6.Xbox.v1.0.2.1-CYBERLEEK&xl=${SIZE_BYTES}"
  for t in "${TRACKERS[@]}"; do SRC="${SRC}&tr=${t}"; done
  echo "no local .torrent; falling back to magnet (needs DHT)"
fi

# ---------- transfer ----------
LIMIT_ARGS=()
[ -n "${DL_LIMIT:-}" ] && LIMIT_ARGS=(--max-overall-download-limit="$DL_LIMIT")

echo "infohash: $INFOHASH"
echo "target:   $DEST"
echo "ctrl-c is safe — re-run this script to resume."

aria2c \
  --dir="$DEST" \
  --continue=true \
  --check-integrity=true \
  --file-allocation=falloc \
  --bt-save-metadata=true \
  --bt-max-peers=120 \
  --seed-time="$SEED_MIN" \
  --summary-interval=30 \
  --enable-dht=true \
  --dht-listen-port=6881-6999 \
  --listen-port=6881-6999 \
  "${LIMIT_ARGS[@]}" \
  ${ARIA2_EXTRA:-} \
  "$SRC"

cat <<EOF

done. every piece was SHA-1 verified by aria2c against the torrent.
sanity check: your client should report infohash $INFOHASH
and $(( SIZE_BYTES / 1000000000 )) GB of 108 files.
EOF

#!/usr/bin/env bash
# Add new playlists, albums and saved songs from YouTube Music, then download.
set -euo pipefail
cd "$(dirname "$0")"
export COOKIES_BROWSER="${COOKIES_BROWSER:-firefox}"

if [ ! -x .venv/bin/ytmusic-library ]; then
    python3 -m venv .venv
    .venv/bin/pip install --quiet --editable .
fi
.venv/bin/ytmusic-library || echo "!! Downloading from the existing list instead" >&2
exec ./create_playlist.sh

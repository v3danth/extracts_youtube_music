#!/usr/bin/env bash
# Download new songs for every playlist into $MUSIC_DIR/<playlist>/.
#
# Sources:
#   playlists.txt   one "name url" per line; the name may contain spaces
#   *.urls          one video URL per line; the file name is the playlist name
#
# Environment:
#   MUSIC_DIR       where the folders go      (default: ~/Music/Playlists)
#   ARCHIVE_DIR     lists of downloaded songs (default: .archive in this repo)
#   COOKIES_BROWSER browser to borrow a login from, for private playlists
#                   (for example: firefox)
set -uo pipefail
cd "$(dirname "$0")" || exit 1

MUSIC_DIR="${MUSIC_DIR:-$HOME/Music/Playlists}"
ARCHIVE_DIR="${ARCHIVE_DIR:-$PWD/.archive}"
failed=0

warn() {
    echo "!! $*" >&2
    failed=1
}

# list_songs <playlist url>: print one video URL per available song.
# The login is used only here. Downloading while logged in risks the account.
list_songs() {
    if [ -n "${COOKIES_BROWSER:-}" ]; then
        set -- --cookies-from-browser "$COOKIES_BROWSER" "$@"
    fi
    yt-dlp --flat-playlist --yes-playlist --print '%(title)s	%(url)s' "$@" </dev/null |
        awk -F '\t' '$1 != "[Private video]" && $1 != "[Deleted video]" { print $NF }'
}

# download <playlist>: download the video URLs given on stdin.
download() {
    local playlist="$1"
    echo "== $playlist"
    mkdir -p "$MUSIC_DIR/$playlist"
    # One archive per playlist, so a song can be in several playlists.
    # The pauses keep YouTube from rate limiting long runs.
    yt-dlp \
        --download-archive "$ARCHIVE_DIR/$playlist.txt" \
        --no-playlist \
        --sleep-interval 3 \
        --max-sleep-interval 8 \
        -x \
        --audio-format mp3 \
        --audio-quality 0 \
        --embed-metadata \
        --embed-thumbnail \
        --convert-thumbnails jpg \
        -o "$MUSIC_DIR/${playlist//%/%%}/%(title)s [%(id)s].%(ext)s" \
        -a - || warn "$playlist: some songs failed, see the errors above"
}

for tool in yt-dlp ffmpeg; do
    command -v "$tool" >/dev/null || { echo "Missing $tool: brew install $tool" >&2; exit 1; }
done
mkdir -p "$ARCHIVE_DIR" || exit 1

if [ -f playlists.txt ]; then
    while read -r line || [ -n "$line" ]; do
        case "$line" in ''|'#'*) continue ;; esac
        name="${line% *}"
        url="${line##* }"
        case "$line" in
            *' http'*) ;;
            *) warn "playlists.txt: expected 'name url', got '$line'"; continue ;;
        esac
        if songs="$(list_songs "$url")" && [ -n "$songs" ]; then
            download "$name" <<< "$songs"
        else
            warn "$name: could not read the playlist (private ones need COOKIES_BROWSER)"
        fi
    done < playlists.txt
fi

for f in *.urls; do
    [ -e "$f" ] || continue
    download "${f%.urls}" < "$f"
done

exit "$failed"

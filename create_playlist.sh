#!/usr/bin/env bash
# Download new songs for every playlist into $MUSIC_DIR/<playlist>/, numbered in
# playlist order, with a <playlist>.m3u8 file that lists them in that order.
# Mysongs/ collects all the .m3u8 files, plus one that lists every song once.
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

# order_songs <playlist> <video URLs>: number the files by playlist position.
# Runs every time, so files follow songs that moved. Songs no longer in the
# playlist are kept as "999 - ..." and left out of the .m3u8 file.
order_songs() {
    local playlist="$1" songs="$2" dir="$MUSIC_DIR/$1"
    local file name id position target
    for file in "$dir"/*'].mp3'; do
        [ -e "$file" ] || continue
        name="${file##*/}"
        id="${name%].mp3}"
        id="${id##*\[}"
        position="$(grep -nF -- "v=$id" <<< "$songs" | head -n 1 | cut -d: -f1)"
        # Every name starts with a three-digit number and " - ".
        target="$dir/$(printf '%03d' "${position:-999}") - ${name:6}"
        [ "$file" = "$target" ] || mv -n "$file" "$target"
    done

    {
        echo '#EXTM3U'
        for file in "$dir"/*'].mp3'; do
            name="${file##*/}"
            case "$name" in '*'*|'999 - '*) ;; *) echo "$name" ;; esac
        done
    } > "$dir/$playlist.m3u8"
}

# download <playlist> <video URLs>: fetch new songs, then put all in order.
download() {
    local playlist="$1" songs="$2"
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
        -o "$MUSIC_DIR/${playlist//%/%%}/000 - %(title)s [%(id)s].%(ext)s" \
        -a - <<< "$songs" || warn "$playlist: some songs failed, see the errors above"
    order_songs "$playlist" "$songs"
}

# collect_playlists: gather every .m3u8 in one folder, so a phone player can
# import them without opening each playlist's folder. Rebuilt on every run.
collect_playlists() {
    local dir="$MUSIC_DIR/Mysongs" file name
    mkdir -p "$dir"
    rm -f "$dir"/*.m3u8
    for file in "$MUSIC_DIR"/*/*.m3u8; do
        [ -e "$file" ] || continue
        name="$(basename "$(dirname "$file")")"
        FOLDER="$name" awk '/^#/ { print; next } { print "../" ENVIRON["FOLDER"] "/" $0 }' \
            "$file" > "$dir/$name.m3u8"
    done
    # A song in several playlists has the same "[id].mp3" ending in each.
    {
        echo '#EXTM3U'
        cat "$dir"/*.m3u8 | awk '!/^#/ && !seen[substr($0, length($0) - 15)]++'
    } > "$dir/All songs.tmp"
    mv "$dir/All songs.tmp" "$dir/All songs.m3u8"
}

for tool in yt-dlp ffmpeg; do
    command -v "$tool" >/dev/null || { echo "Missing $tool: brew install $tool" >&2; exit 1; }
done
mkdir -p "$ARCHIVE_DIR" || exit 1

# Two runs at once would rename and download over each other.
lock="$ARCHIVE_DIR/.pid"
if [ -f "$lock" ] && kill -0 "$(cat "$lock")" 2>/dev/null; then
    echo "A download is already running (process $(cat "$lock")). Try again when it ends." >&2
    exit 1
fi
echo "$$" > "$lock"
trap 'rm -f "$lock"' EXIT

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
            download "$name" "$songs"
        else
            warn "$name: could not read the playlist (private ones need COOKIES_BROWSER)"
        fi
    done < playlists.txt
fi

for f in *.urls; do
    [ -e "$f" ] || continue
    download "${f%.urls}" "$(cat "$f")"
done

collect_playlists

exit "$failed"

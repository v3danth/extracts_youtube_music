# YouTube Music playlists to MP3

Needs `yt-dlp` and `ffmpeg` (`brew install yt-dlp ffmpeg`).

1. Copy `playlists.example.txt` to `playlists.txt` and add each playlist as
   `name link`.
2. Run `./create_playlist.sh`. Run it again whenever you want new songs.

## Everything in your library

`./update.sh` finds new playlists, albums and saved songs in your YouTube Music
library, adds them, then downloads. It uses your Firefox login (set
`COOKIES_BROWSER` for another browser) only to read the library.

To leave a playlist out, put `#` in front of its line in `playlists.txt`. If you
delete the line, the playlist is added again. Liked Music is not included.

## Files

Songs go to `~/Music/Playlists/<name>/`. Set `MUSIC_DIR` to change that.

Files are numbered in playlist order (`001 - ...`), and each folder has a
`<name>.m3u8` playlist in the same order. Both are updated on every run.

The `Mysongs` folder has a copy of every `.m3u8` file, plus `All songs.m3u8`, so
a phone player can import them all from one place.

- **Private playlists:** `COOKIES_BROWSER=firefox ./create_playlist.sh`. The
  login is only used to read the playlists, not to download songs.
- **"403 Forbidden" or "not a bot" errors:** update first with
  `brew upgrade yt-dlp`; YouTube regularly breaks older versions.
- **No usable link:** use `extract.js` to make a `<name>.urls` file.
- **Lists in `done/`** are ignored. Move one back here to download it again.
- **Download again:** delete that playlist's file in `.archive/`.
- **Removed songs:** removing a song from a playlist does not delete its MP3.
  It is renamed to `999 - ...` and left out of the `.m3u8` file.

## Phone (GrapheneOS)

Share `~/Music/Playlists` using Syncthing on the Mac and Syncthing-Fork on the
phone, then open the synced folder in a player with folder browsing, such as
Fossify Music Player. If the player sorts by title instead of file name, import
the `.m3u8` file to get the playlist order.

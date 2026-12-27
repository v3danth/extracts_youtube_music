# YouTube Music playlists to MP3

Needs `yt-dlp` and `ffmpeg` (`brew install yt-dlp ffmpeg`).

1. Copy `playlists.example.txt` to `playlists.txt` and add each playlist as
   `name link`.
2. Run `./create_playlist.sh`. Run it again whenever you want new songs.

Songs go to `~/Music/Playlists/<name>/`. Set `MUSIC_DIR` to change that.

- **Private playlists:** `COOKIES_BROWSER=firefox ./create_playlist.sh`. The
  login is only used to read the playlists, not to download songs.
- **"403 Forbidden" or "not a bot" errors:** update first with
  `brew upgrade yt-dlp`; YouTube regularly breaks older versions.
- **No usable link:** use `extract.js` to make a `<name>.urls` file.
- **Lists in `done/`** are ignored. Move one back here to download it again.
- **Download again:** delete that playlist's file in `.archive/`.
- **Removed songs:** removing a song from a playlist does not delete its MP3.

## Phone (GrapheneOS)

Share `~/Music/Playlists` using Syncthing on the Mac and Syncthing-Fork on the
phone, then open the synced folder in a player with folder browsing, such as
Fossify Music Player.

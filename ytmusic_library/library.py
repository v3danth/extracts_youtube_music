"""Read-only access to the library, using a browser's existing login."""

from typing import NamedTuple

from yt_dlp import YoutubeDL
from yt_dlp.cookies import extract_cookies_from_browser
from ytmusicapi import YTMusic

from .playlists import PLAYLIST_URL, Playlist

MAX_ITEMS = 5000


class Library(NamedTuple):
    playlists: list[Playlist]
    songs: list[str]


def _client(browser: str) -> YTMusic:
    """Build the login in memory, so cookies are never written to disk."""
    cookies = {
        cookie.name: cookie.value
        for cookie in extract_cookies_from_browser(browser)
        if cookie.domain.endswith("youtube.com") and not cookie.is_expired()
    }
    if "__Secure-3PAPISID" not in cookies:
        raise RuntimeError(f"no YouTube login found in {browser}; sign in there and try again")
    return YTMusic(
        {
            "accept": "*/*",
            # ytmusicapi replaces this placeholder with a signature on each request.
            "authorization": "SAPISIDHASH placeholder",
            "content-type": "application/json",
            "cookie": "; ".join(f"{name}={value}" for name, value in cookies.items()),
            "origin": "https://music.youtube.com",
            "user-agent": "Mozilla/5.0",
            "x-goog-authuser": "0",
        }
    )


def fetch_library(browser: str) -> Library:
    """Playlists and albums (both are download lists), plus individually saved songs."""
    client = _client(browser)
    lists = [
        *client.get_library_playlists(limit=None),
        *client.get_library_albums(limit=MAX_ITEMS),
    ]
    return Library(
        playlists=[Playlist(e["title"], e["playlistId"]) for e in lists if e.get("playlistId")],
        songs=[
            song["videoId"]
            for song in client.get_library_songs(limit=MAX_ITEMS)
            if song.get("videoId")
        ],
    )


def video_ids(list_id: str, browser: str) -> set[str]:
    """Songs in one playlist or album. Raises if the list cannot be read."""
    options = {"extract_flat": True, "quiet": True, "no_warnings": True}
    with YoutubeDL({**options, "cookiesfrombrowser": (browser,)}) as downloader:
        found = downloader.extract_info(PLAYLIST_URL.format(list_id), download=False)
    return {entry["id"] for entry in found["entries"]}

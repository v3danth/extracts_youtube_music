"""Rules for what belongs in playlists.txt. No file or network access."""

import re
import unicodedata
from collections.abc import Collection, Iterable, Iterator
from itertools import count
from typing import NamedTuple

LIST_ID = re.compile(r"[?&]list=([\w-]+)")
PLAYLIST_LINE = re.compile(r"\s*#?\s*(?P<name>.+) https?://\S+\s*")
PLAYLIST_URL = "https://www.youtube.com/playlist?list={}"

# Built-in lists: liked music (unreadable by yt-dlp), watch later, saved episodes.
AUTOMATIC_LISTS = frozenset({"LM", "WL", "SE"})


class Playlist(NamedTuple):
    name: str
    list_id: str

    @property
    def line(self) -> str:
        """The playlists.txt entry that create_playlist.sh reads."""
        return f"{self.name} {PLAYLIST_URL.format(self.list_id)}"


def folder_name(title: str) -> str:
    """Titles become folder names and line prefixes, so drop what breaks either."""
    return " ".join(title.replace("/", "-").split()).lstrip(".#- ") or "Untitled"


def _folder_key(name: str) -> str:
    """macOS treats names that differ only in case or accent encoding as one folder."""
    return unicodedata.normalize("NFC", name).casefold()


def _unique_name(name: str, taken: Collection[str]) -> str:
    """Two playlists with one title would share a folder and renumber each other."""
    candidates = (name if n == 1 else f"{name} ({n})" for n in count(1))
    return next(c for c in candidates if _folder_key(c) not in taken)


def new_playlists(listed: str, found: Iterable[Playlist]) -> Iterator[Playlist]:
    """Playlists missing from the playlists.txt text. Commented-out lines count as
    listed, so commenting a playlist out keeps it from being added again."""
    seen = set(LIST_ID.findall(listed)) | AUTOMATIC_LISTS
    lines = map(PLAYLIST_LINE.fullmatch, listed.splitlines())
    taken = {_folder_key(line["name"]) for line in lines if line}
    for playlist in found:
        if playlist.list_id in seen:
            continue
        name = _unique_name(folder_name(playlist.name), taken)
        seen.add(playlist.list_id)
        taken.add(_folder_key(name))
        yield Playlist(name, playlist.list_id)


def uncovered(songs: Iterable[str], covered: Collection[str]) -> list[str]:
    """Saved songs that no playlist or album already downloads, in library order."""
    return [song for song in dict.fromkeys(songs) if song not in covered]

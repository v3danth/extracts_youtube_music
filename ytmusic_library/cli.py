"""Command line: add new library items to playlists.txt and Library songs.urls."""

import argparse
import logging
import os
from collections.abc import Sequence
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from .library import fetch_library, video_ids
from .playlists import LIST_ID, new_playlists, uncovered

logger = logging.getLogger(__name__)

PLAYLISTS_FILE = "playlists.txt"
SONGS_FILE = "Library songs.urls"
VIDEO_URL = "https://www.youtube.com/watch?v={}\n"
PARALLEL_READS = 4


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="ytmusic-library", description=__doc__)
    parser.add_argument("--folder", type=Path, default=Path.cwd(), help="where the lists are kept")
    parser.add_argument(
        "--browser",
        default=os.environ.get("COOKIES_BROWSER") or "firefox",
        help="browser signed in to YouTube Music (default: %(default)s)",
    )
    return parser


def _read(path: Path) -> str:
    return path.read_text(encoding="utf-8") if path.exists() else ""


def update(folder: Path, browser: str) -> None:
    """Only ever adds playlists, so names and choices in playlists.txt are kept."""
    library = fetch_library(browser)
    path = folder / PLAYLISTS_FILE
    listed = _read(path)
    added = list(new_playlists(listed, library.playlists))
    if added:
        separator = "" if not listed or listed.endswith("\n") else "\n"
        with path.open("a", encoding="utf-8") as file:
            file.write(separator + "".join(f"{playlist.line}\n" for playlist in added))
    logger.info("new playlists and albums: %s", ", ".join(p.name for p in added) or "none")

    active = [line for line in _read(path).splitlines() if not line.lstrip().startswith("#")]
    list_ids = LIST_ID.findall("\n".join(active))
    with ThreadPoolExecutor(PARALLEL_READS) as pool:
        covered = set().union(*pool.map(lambda list_id: video_ids(list_id, browser), list_ids))
    songs = uncovered(library.songs, covered)
    (folder / SONGS_FILE).write_text("".join(map(VIDEO_URL.format, songs)), encoding="utf-8")
    logger.info("saved songs outside any playlist or album: %d", len(songs))


def main(argv: Sequence[str] | None = None) -> int:
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    args = _parser().parse_args(argv)
    try:
        update(args.folder, args.browser)
    except Exception as error:  # Any failure here is a network, login or site change.
        logger.error("could not update the library: %s", error)
        return 1
    return 0

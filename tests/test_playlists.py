import unittest

from ytmusic_library import Playlist, new_playlists, uncovered
from ytmusic_library.playlists import folder_name

LISTED = """# comment
Chill Mix https://music.youtube.com/playlist?list=PLone
# Skipped https://www.youtube.com/playlist?list=PLtwo
"""

NAMES = {
    "AC/DC": "AC-DC",
    "  two   spaces ": "two spaces",
    "#hits": "hits",
    "..": "Untitled",
    "[OST] - Saga": "[OST] - Saga",
}


class PlaylistsTest(unittest.TestCase):
    def added(self, *found: tuple[str, str]) -> list[Playlist]:
        return list(new_playlists(LISTED, [Playlist(*entry) for entry in found]))

    def test_folder_names(self) -> None:
        for title, expected in NAMES.items():
            with self.subTest(title=title):
                self.assertEqual(folder_name(title), expected)

    def test_listed_commented_and_automatic_are_not_added(self) -> None:
        found = [("Renamed", "PLone"), ("Skipped", "PLtwo"), ("Liked", "LM"), ("Later", "WL")]
        self.assertEqual(self.added(*found), [])

    def test_same_playlist_is_added_once(self) -> None:
        self.assertEqual(self.added(("New", "PL3"), ("New", "PL3")), [Playlist("New", "PL3")])

    def test_clashing_folder_names_are_numbered(self) -> None:
        names = [p.name for p in self.added(("chill mix", "PL3"), ("Chill Mix", "PL4"))]
        self.assertEqual(names, ["chill mix (2)", "Chill Mix (3)"])

    def test_line_format(self) -> None:
        line = "A B https://www.youtube.com/playlist?list=PL3"
        self.assertEqual(Playlist("A B", "PL3").line, line)

    def test_uncovered_keeps_order_without_repeats(self) -> None:
        self.assertEqual(uncovered(["c", "a", "b", "c"], {"a"}), ["c", "b"])


if __name__ == "__main__":
    unittest.main()

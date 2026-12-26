import io
import sys
import unittest
import urllib.error
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / ".github" / "scripts"))

import post_audio_previews as previews_module
from post_audio_previews import AudioPreview, Environment, FailedPreview

ENVIRONMENT = Environment("7", "0123456789abcdef", "owner/repo", "secret")


def make_preview(path: str) -> AudioPreview:
    return AudioPreview(
        path=path,
        audio_url=f"https://proxy.test/{path}",
        waveform_url=f"https://proxy.test/{path}.waveform.png",
        duration_seconds=1.5,
        peak_decibels=-3.0,
    )


class PlayerPageTests(unittest.TestCase):
    def test_page_holds_heading_per_folder_and_player_per_sound(self) -> None:
        page = previews_module.build_player_page(
            [make_preview("assets/sfx/b/two.wav"), make_preview("assets/sfx/a/one.wav"), make_preview("assets/sfx/a/zed.wav")]
        )

        self.assertEqual(page.count("<h2>"), 2)
        self.assertLess(page.index("assets/sfx/a/"), page.index("assets/sfx/b/"))
        self.assertEqual(page.count("<audio controls"), 3)
        self.assertTrue('preload="none" src="https://proxy.test/assets/sfx/a/one.wav"' in page)
        self.assertTrue("1.50 s, peak -3.0 dB" in page)

    def test_page_holds_no_player_for_failed_preview(self) -> None:
        page = previews_module.build_player_page([make_preview("a/one.wav"), FailedPreview("a/bad.wav", "boom")])

        self.assertEqual(page.count("<audio"), 1)
        self.assertNotIn("bad.wav", page)

    def test_page_escapes_html_in_file_names(self) -> None:
        page = previews_module.build_player_page([make_preview('a/"><script>x</script>.wav')])

        self.assertNotIn("<script>", page)
        self.assertTrue("&lt;script&gt;" in page)
        self.assertEqual(page.count("<audio"), 1)

    def test_comment_links_point_at_page_anchor(self) -> None:
        preview = make_preview("assets/sfx/miss/miss_1.wav")
        comment = previews_module.build_comment([preview], "https://proxy.test/player.html")
        anchor = previews_module.anchor_of(preview.path)

        self.assertEqual(comment.count(f"(https://proxy.test/player.html#{anchor})"), 2)
        self.assertTrue(f'<section id="{anchor}">' in previews_module.build_player_page([preview]))

    def test_page_and_comment_share_distinct_anchor_per_path_when_paths_collide(self) -> None:
        previews = [make_preview("a/b.wav"), make_preview("a-b.wav"), make_preview("a/\u00e9.wav"), make_preview("a/\u00e8.wav")]
        anchors = [previews_module.anchor_of(preview.path) for preview in previews]
        page = previews_module.build_player_page(previews)
        comment = previews_module.build_comment(previews, "https://proxy.test/player.html")

        self.assertEqual(len(set(anchors)), 4)

        for anchor in anchors:
            self.assertTrue(f'<section id="{anchor}">' in page)
            self.assertEqual(comment.count(f"player.html#{anchor})"), 2)

    def test_comment_links_raw_audio_when_there_is_no_page(self) -> None:
        comment = previews_module.build_comment([make_preview("a/one.wav")], None)

        self.assertEqual(comment.count("(https://proxy.test/a/one.wav)"), 2)


class UploadTests(unittest.TestCase):
    def test_upload_puts_page_in_run_folder_as_html(self) -> None:
        uploaded = {}

        def fake_upload(file_path: str, key: str, upload_key: str, content_type: str) -> None:
            uploaded.update(key=key, content_type=content_type, body=Path(file_path).read_text())

        with mock.patch.object(previews_module, "upload", fake_upload):
            url = previews_module.upload_player_page([make_preview("a/one.wav")], ENVIRONMENT)

        self.assertEqual(uploaded["key"], "pr-previews/7/01234567/audio.html")
        self.assertEqual(uploaded["content_type"], "text/html; charset=utf-8")
        self.assertTrue("<audio" in uploaded["body"])
        self.assertTrue(url.endswith("/pr-previews/7/01234567/audio.html"))

    def test_script_links_raw_audio_and_fails_when_page_upload_fails(self) -> None:
        posted = []
        error = urllib.error.HTTPError("u", 500, "boom", {}, None)

        with (
            mock.patch.object(previews_module.Environment, "from_os", return_value=ENVIRONMENT),
            mock.patch.object(previews_module, "preview_one", return_value=make_preview("a/one.wav")),
            mock.patch.object(previews_module, "upload_player_page", side_effect=error),
            mock.patch.object(previews_module, "post_comment", lambda environment, body: posted.append(body)),
            mock.patch.object(Path, "read_text", return_value="a/one.wav"),
            mock.patch.object(sys, "argv", ["x", "list.txt"]),
        ):
            self.assertEqual(previews_module.main(), 1)

        self.assertTrue("(https://proxy.test/a/one.wav)" in posted[0])

    def test_script_reports_failed_comment_when_comment_listing_is_not_json(self) -> None:
        with (
            mock.patch.object(previews_module.Environment, "from_os", return_value=ENVIRONMENT),
            mock.patch.object(previews_module, "preview_one", return_value=make_preview("a/one.wav")),
            mock.patch.object(previews_module, "upload_player_page", return_value="https://proxy.test/audio.html"),
            mock.patch.object(previews_module, "gh_api", return_value="not json"),
            mock.patch.object(Path, "read_text", return_value="a/one.wav"),
            mock.patch.object(sys, "argv", ["x", "list.txt"]),
            mock.patch.object(sys, "stderr", new_callable=io.StringIO) as stderr,
        ):
            self.assertEqual(previews_module.main(), 1)

        self.assertTrue("comment failed" in stderr.getvalue())


if __name__ == "__main__":
    unittest.main()

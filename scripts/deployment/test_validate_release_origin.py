import unittest

from validate_release_origin import validate_origin


class ReleaseOriginTests(unittest.TestCase):
    def test_valid_origins(self):
        for url in ("https://api.reqviora.lk", "https://api.reqviora.lk:8443/",
                    "https://8.8.8.8", "https://[2606:4700:4700::1111]"):
            with self.subTest(url=url):
                self.assertEqual(validate_origin(url), url.rstrip("/"))

    def test_invalid_origins(self):
        for url in ("", "http://api.reqviora.lk", "https://api.reqviora.lk/path",
                    "https://api.reqviora.lk?", "https://api.reqviora.lk#",
                    "https://user@api.reqviora.lk", "https://api.reqviora.lk:bad",
                    "https://api.reqviora.lk:65536", "https://api.reqviora.lk:0",
                    "https://api.reqviora.lk:", "https://localhost.",
                    "https://[2606:4700:4700::1111]junk",
                    "https://127.0.0.2", "https://127.1", "https://0x7f000001",
                    "https://10.0.0.1", "https://[::1]", "https://[fc00::1]",
                    "https://[::ffff:127.0.0.1]", "https://169.254.169.254",
                    "https://api.example.test", "https://api.example.com",
                    "https://api.reqviora.lk\\other", "https://api%2ereqviora.lk",
                    "https://api.reqviora.lk\n"):
            with self.subTest(url=url):
                with self.assertRaises(ValueError):
                    validate_origin(url)


if __name__ == "__main__":
    unittest.main()

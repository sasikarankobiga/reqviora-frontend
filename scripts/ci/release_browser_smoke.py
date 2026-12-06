"""Serve and launch the actual JS and Wasm release builds on loopback."""

import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from time import perf_counter
from urllib.parse import parse_qs, urlparse

from playwright.sync_api import sync_playwright


STUDIO_LINK = "/projects/00000000-0000-4000-8000-000000000001/studio/8"


class ReleaseHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".mjs": "text/javascript",
        ".wasm": "application/wasm",
    }

    def log_message(self, *_):
        pass

    def do_GET(self):
        if urlparse(self.path).path in {"/login", STUDIO_LINK}:
            self.path = "/index.html"
        try:
            super().do_GET()
        except (BrokenPipeError, ConnectionAbortedError, ConnectionResetError):
            # Reloading can cancel unfinished requests from the previous page.
            pass

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def verify_signed_out_studio_link(page, origin):
    response = page.goto(origin + STUDIO_LINK, wait_until="domcontentloaded")
    if response is None or not response.ok:
        raise RuntimeError("Host did not serve the Studio deep link")

    def redirected_to_login(url):
        parts = urlparse(url)
        return (
            parts.path == "/login"
            and parse_qs(parts.query).get("from") == [STUDIO_LINK]
        )

    page.wait_for_url(redirected_to_login, timeout=45000)
    page.wait_for_function("window.reqvioraPainted === true", timeout=45000)
    print("Signed-out Studio link redirects to login and preserves the route", flush=True)


def verify_build(browser, directory, entrypoint):
    if not (directory / "index.html").is_file():
        raise RuntimeError(f"Release build is missing from {directory}")
    with ThreadingHTTPServer(
        ("127.0.0.1", 0), partial(ReleaseHandler, directory=directory)
    ) as server:
        server_thread = Thread(target=server.serve_forever)
        server_thread.start()
        try:
            context = browser.new_context(
                viewport={"width": 320, "height": 800},
                locale="en-US",
                service_workers="block",
            )
            try:
                page = context.new_page()
                page.add_init_script(
                    """window.addEventListener('flutter-first-frame',
                       () => { window.reqvioraPainted = true; }, {once: true});"""
                )
                origin = f"http://127.0.0.1:{server.server_port}"
                url = origin + "/login"
                for width in (320, 768, 1440):
                    page.set_viewport_size({"width": width, "height": 800})
                    started = perf_counter()
                    with page.expect_response(
                        lambda response: urlparse(response.url).path == entrypoint
                        and response.ok,
                        timeout=45000,
                    ):
                        if width == 320:
                            response = page.goto(url, wait_until="domcontentloaded")
                        else:
                            response = page.reload(wait_until="domcontentloaded")
                        if response is None or not response.ok:
                            status = response.status if response else "no navigation response"
                            raise RuntimeError(f"Unable to serve the login route: {status}")
                    page.wait_for_function("window.reqvioraPainted === true", timeout=45000)
                    page.wait_for_url(url)
                    if page.evaluate("document.documentElement.scrollWidth > innerWidth"):
                        raise RuntimeError(f"The login page overflows horizontally at {width}px")
                    elapsed_ms = (perf_counter() - started) * 1000
                    print(f"{entrypoint} at {width}px: {elapsed_ms:.0f} ms to first frame", flush=True)
                verify_signed_out_studio_link(page, origin)
            finally:
                context.close()
        finally:
            server.shutdown()
            server_thread.join()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("browser", choices=("chrome", "firefox", "msedge", "webkit"))
    parser.add_argument("runtime", choices=("js", "wasm"))
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    with sync_playwright() as playwright:
        if args.browser in ("chrome", "msedge"):
            browser = playwright.chromium.launch(
                channel=args.browser,
                # The isolated headless runner may lack a hardware GPU.
                args=["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
            )
        else:
            browser = getattr(playwright, args.browser).launch()
        try:
            print(f"Browser: {args.browser} {browser.version}", flush=True)
            verify_build(browser, args.directory, f"/main.dart.{args.runtime}")
        finally:
            browser.close()


if __name__ == "__main__":
    main()

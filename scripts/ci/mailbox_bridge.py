"""Loopback-only CORS bridge for the disposable CI SMTP mailbox."""
import json
import re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.request import urlopen

ORIGIN = "http://127.0.0.1:3011"
MAILPIT = "http://127.0.0.1:8025"
ALLOWED = re.compile(r"/api/v1/(?:messages|message/[A-Za-z0-9_-]{1,128})")

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass  # Do not log message identifiers or verification tokens.

    def do_GET(self):
        origin = self.headers.get("Origin")
        if origin != ORIGIN or not ALLOWED.fullmatch(self.path):
            self.send_error(403)
            return
        try:
            with urlopen(MAILPIT + self.path, timeout=5) as response:
                body = response.read(2_000_001)
            if len(body) > 2_000_000:
                raise ValueError("Oversized fixture response")
            json.loads(body)
        except (OSError, ValueError):
            self.send_error(502)
            return
        self.send_response(200)
        self.send_header("Access-Control-Allow-Origin", ORIGIN)
        self.send_header("Vary", "Origin")
        self.send_header("Content-Type", "application/json")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

if __name__ == "__main__":
    ThreadingHTTPServer(("127.0.0.1", 8026), Handler).serve_forever()

"""Loopback-only input provider fixture for authenticated browser tests."""

import json
from http.server import BaseHTTPRequestHandler, HTTPServer


class VoiceFixture(BaseHTTPRequestHandler):
    attempts = 0

    def do_GET(self):
        self.respond(200 if self.path == "/health" else 404, {})

    def do_POST(self):
        if self.path == "/v1/chat/completions":
            length = int(self.headers.get("Content-Length", "0"))
            if not 0 < length < 100_000:
                self.respond(400, {})
                return
            prompt = self.rfile.read(length)
            if b"Members need to sign in" not in prompt:
                self.respond(400, {})
                return
            self.respond(200, {
                "choices": [{"message": {"content": json.dumps({
                    "contractVersion": "1.0",
                    "candidates": [{
                        "id": "REQ-LOGIN",
                        "title": "Sign in",
                        "description": "Members need to sign in",
                        "languageCode": "en",
                        "confidence": 0.95,
                        "evidence": [{
                            "sourceId": "SRC-INPUT",
                            "locator": "line 1",
                            "quote": "Members need to sign in",
                        }],
                    }],
                })}}],
                "usage": {"prompt_tokens": 13, "completion_tokens": 18,
                          "total_tokens": 31},
            })
            return
        if self.path != "/v1/audio/transcriptions":
            self.respond(404, {})
            return
        length = int(self.headers.get("Content-Length", "0"))
        if not 0 < length < 100_000:
            self.respond(400, {})
            return
        audio = self.rfile.read(length)
        if b"RIFF" not in audio or b"WAVE" not in audio:
            self.respond(400, {})
            return
        VoiceFixture.attempts += 1
        if VoiceFixture.attempts == 1:
            self.respond(503, {"error": "Fixture first-attempt failure"})
            return
        self.respond(200, {
            "text": "Library members must search the catalogue.",
            "usage": {"input_tokens": 7, "output_tokens": 3, "total_tokens": 10},
        })

    def respond(self, status, payload):
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    with HTTPServer(("127.0.0.1", 8030), VoiceFixture) as server:
        server.serve_forever()

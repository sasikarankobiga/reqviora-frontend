"""Loopback-only input provider fixture for authenticated browser tests."""

import json
from http.server import BaseHTTPRequestHandler, HTTPServer


class VoiceFixture(BaseHTTPRequestHandler):
    attempts = 0

    def do_GET(self):
        self.respond(200 if self.path == "/health" else 404, {})

    def read_payload(self):
        limit = 100_000
        if self.headers.get("Transfer-Encoding", "").lower() == "chunked":
            payload = bytearray()
            while True:
                size = int(self.rfile.readline(128).split(b";", 1)[0].strip(), 16)
                if size == 0:
                    if self.rfile.readline(128) != b"\r\n":
                        raise ValueError("Unexpected chunk trailer")
                    return bytes(payload)
                if size < 0 or len(payload) + size >= limit:
                    raise ValueError("Fixture payload too large")
                chunk = self.rfile.read(size)
                if len(chunk) != size or self.rfile.read(2) != b"\r\n":
                    raise ValueError("Invalid chunk")
                payload.extend(chunk)
        length = int(self.headers.get("Content-Length", "0"))
        if not 0 < length < limit:
            raise ValueError("Invalid fixture payload length")
        return self.rfile.read(length)

    def do_POST(self):
        try:
            payload = self.read_payload()
        except (ValueError, OSError):
            self.respond(400, {})
            return
        if self.path == "/v1/chat/completions":
            prompt = payload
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
        audio = payload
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

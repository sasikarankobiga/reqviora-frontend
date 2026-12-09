"""Validate the public HTTPS API origin for a web release candidate.

Syntax and literal-address checks only; no DNS lookup or network requests.
An operator must separately approve DNS, TLS, routing and CORS.
"""
import ipaddress
import os
import re
from urllib.parse import urlsplit


def validate_origin(raw: str) -> str:
    if not raw or any(c.isspace() or ord(c) < 32 or ord(c) == 127 for c in raw):
        raise ValueError("A public HTTPS backend origin is required.")
    if any(c in raw for c in ("\\", "?", "#", "%")):
        raise ValueError("An origin must not contain escaped characters, query or fragment.")
    try:
        url = urlsplit(raw)
        port = url.port
        host = url.hostname
    except ValueError:
        raise ValueError("Invalid backend host or port.") from None
    if (url.scheme != "https" or not host or "@" in url.netloc
            or url.path not in ("", "/") or url.netloc.endswith(":")
            or (port is not None and port == 0)):
        raise ValueError("An HTTPS backend origin without credentials or path is required.")
    # Reject ambiguous authorities (for example a bracketed address followed
    # by stray characters); urlsplit alone accepts some of these forms.
    authority = r"\[[0-9a-fA-F:.]+\](?::[0-9]+)?" if ":" in host else r"[a-zA-Z0-9.-]+(?::[0-9]+)?"
    if not re.fullmatch(authority, url.netloc):
        raise ValueError("Invalid backend authority.")
    host = host.lower()
    if host.endswith("."):
        raise ValueError("Use the canonical backend hostname without a trailing dot.")
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        address = None
    if address is not None:
        if not address.is_global or address.is_multicast or address.is_reserved:
            raise ValueError("A public backend address is required.")
    else:
        labels = host.split(".")
        if (len(host) > 253 or len(labels) < 2
                or any(not re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?", label)
                       for label in labels)
                or not re.fullmatch(r"[a-z][a-z0-9-]*", labels[-1])
                or labels[-1] in {"localhost", "local", "invalid", "test", "example", "internal", "onion"}
                or host in {"example.com", "example.net", "example.org"}
                or host.endswith((".example.com", ".example.net", ".example.org"))):
            raise ValueError("A configured public backend hostname is required.")
    return raw.rstrip("/")


if __name__ == "__main__":
    try:
        validate_origin(os.environ.get("API_BASE_URL", ""))
    except ValueError as error:
        raise SystemExit(str(error)) from None

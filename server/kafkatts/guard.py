"""Who may talk to the two local HTTP servers.

The supervisor (127.0.0.1:41729) and the model worker behind it listen on loopback only, but any
web page open in a browser on the same PC can still send them requests. A page cannot read a reply
without CORS, yet a plain form POST still arrives and runs. So:

* A request whose Host header is not a loopback name is refused. A DNS-rebinding page sends its
  own host name, even when that name resolves to 127.0.0.1.
* A request from a browser (one that carries Origin or Sec-Fetch-* headers) may only read
  /health, which the Setup Guide polls over file://. It then gets only the fields the guide shows:
  never the last chat line, process ids or file paths.
* A POST with a body must say Content-Type: application/json. A browser cannot send that to
  another site without a CORS preflight, and these servers never grant one.

The Rust bridge, True Kafka TTS (the app), Kafka Doctor and the supervisor itself send JSON with
a loopback Host and no Origin, so none of them is affected.
"""
from __future__ import annotations

from typing import Mapping, Optional

LOOPBACK_NAMES = frozenset({"127.0.0.1", "localhost", "::1"})

# What a web page may read from /health: what install/tutorial.html shows, nothing more.
PAGE_HEALTH_FIELDS = (
    "state", "voice", "backend", "error", "speed",
    "lines", "lines_by_voice", "loading_s", "last_load_s",
)

# The one route a browser may use.
PAGE_ROUTES = frozenset({"/health"})


def is_loopback_host(host: Optional[str]) -> bool:
    """Whether a Host header names this PC. No Host at all (HTTP/1.0) never comes from a browser."""
    if host is None:
        return True
    value = host.strip().lower()
    if value.startswith("["):
        end = value.find("]")
        if end == -1:
            return False
        name, rest = value[1:end], value[end + 1:]
        if rest and not (rest.startswith(":") and rest[1:].isdigit()):
            return False
    else:
        name, sep, port = value.partition(":")
        if sep and not port.isdigit():
            return False
    return name in LOOPBACK_NAMES


def from_browser(headers: Mapping[str, str]) -> bool:
    """Browsers add Origin to every POST and to cross-site fetches, and Sec-Fetch-* to everything
    they send to localhost. Nothing of ours sends either."""
    return any(headers.get(name) is not None
               for name in ("Origin", "Sec-Fetch-Site", "Sec-Fetch-Mode", "Sec-Fetch-Dest"))


def refusal(method: str, route: str, headers: Mapping[str, str]) -> Optional[tuple[int, str]]:
    """(status, reason) when the request must be turned away, else None."""
    if not is_loopback_host(headers.get("Host")):
        return 403, "this server answers only requests addressed to 127.0.0.1"
    if from_browser(headers) and not (method == "GET" and route in PAGE_ROUTES):
        return 403, "web pages may only read /health"
    if method == "POST":
        try:
            length = int(headers.get("Content-Length") or "0")
        except ValueError:
            length = 0
        ctype = (headers.get("Content-Type") or "").split(";", 1)[0].strip().lower()
        if length > 0 and ctype != "application/json":
            return 415, "send the body as Content-Type: application/json"
    return None


def health_for_page(health: Mapping[str, object]) -> dict:
    """The /health a web page gets."""
    return {key: health[key] for key in PAGE_HEALTH_FIELDS if key in health}

"""Every PowerShell script is plain ASCII with no byte-order mark.

get-kafka.ps1 runs as `irm <raw url> | iex`: irm hands iex the text with a UTF-8 byte-order mark still at the
front, which turns the first line into an unknown command (a red error at the top of every update). Windows
PowerShell 5.1 also reads a .ps1 without a mark as the ANSI code page, so any other non-ASCII byte is garbled.
"""

from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = sorted(p for p in ROOT.rglob("*.ps1") if ".git" not in p.parts and "node_modules" not in p.parts)


def test_the_scripts_are_found():
    names = {p.name for p in SCRIPTS}
    assert {"get-kafka.ps1", "install.ps1", "helper-ui.ps1", "common.ps1"} <= names


@pytest.mark.parametrize("path", SCRIPTS, ids=lambda p: str(p.relative_to(ROOT)))
def test_script_is_ascii_without_a_byte_order_mark(path):
    data = path.read_bytes()
    assert not data.startswith(b"\xef\xbb\xbf"), "starts with a UTF-8 byte-order mark"
    bad = [i for i, b in enumerate(data) if b > 127]
    assert not bad, f"{len(bad)} non-ASCII bytes, the first at byte {bad[0]}"

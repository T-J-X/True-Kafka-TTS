"""The three WPF screens share one look, and this keeps it that way (reads the XAML as text; no Windows needed).

helper-ui.ps1, installer-ui.ps1 and download-ui.ps1 each carry their XAML in a here-string. Windows
PowerShell 5.1 only finds a broken name or style when the window opens, so the checks that can be made
from the text are made here: the shared kit is the same in all three, every style and name the XAML
uses exists, text sizes come from one scale, and every button wears a kit style.
"""

import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import pytest

INSTALL = Path(__file__).resolve().parents[1]
SCREENS = ["helper-ui.ps1", "installer-ui.ps1", "download-ui.ps1"]
X = "{http://schemas.microsoft.com/winfx/2006/xaml}"
WPF = "{http://schemas.microsoft.com/winfx/2006/xaml/presentation}"

FONT_SCALE = {10, 11, 12, 13, 15, 20, 26}
# Styles the kit replaced: a screen that still names one was only half moved over.
RETIRED = [
    "LuminousPrimaryPill", "GlassPillBtn", "GlowBluePurplePill", "StopGlassPill", "PromptChip",
    "WinCtrlBtn", "WinCloseBtn", "GlassInputBox", "CapsuleInput", "DarkScrollThumb", "ScrollTrackBtn",
]
# Glow is for the few things that are alive (Kafka's rings, the progress node, the TJX mark), not for boxes.
MAX_COLOURED_GLOWS = 8
TEMPLATES = {WPF + "ControlTemplate", WPF + "DataTemplate"}


def script(name):
    # A Windows checkout may turn LF into CRLF; the checks below read the text either way
    return (INSTALL / name).read_bytes().decode("ascii").replace("\r\n", "\n")


def xaml_of(name):
    found = re.findall(r"\$xamlRaw = @'\n(.*?)\n'@", script(name), re.S)
    assert len(found) == 1, f"{name}: expected one $xamlRaw here-string"
    return found[0].replace("__DISPLAY_FONT__", "Segoe UI").replace("__MONO_FONT__", "Consolas")


def tree_of(name):
    return ET.fromstring(xaml_of(name))


def kit_of(name):
    found = re.findall(r"<!-- KIT:BEGIN.*?<!-- KIT:END -->", xaml_of(name), re.S)
    assert len(found) == 1, f"{name}: expected one KIT:BEGIN ... KIT:END block"
    return found[0]


def names_outside_templates(root):
    """x:Name values a script can reach with FindName: those inside a template are another scope."""
    out = []

    def walk(el):
        if el.tag in TEMPLATES:
            return
        if el.get(X + "Name"):
            out.append(el.get(X + "Name"))
        for child in el:
            walk(child)

    walk(root)
    return out


def test_the_kit_is_the_same_in_all_three_screens():
    kits = {name: kit_of(name) for name in SCREENS}
    assert len(kits[SCREENS[0]]) > 5000
    for name in SCREENS[1:]:
        assert kits[name] == kits[SCREENS[0]], f"{name}: its kit differs from {SCREENS[0]}'s"


@pytest.mark.parametrize("name", SCREENS)
def test_script_is_ascii_with_unix_newlines(name):
    raw = (INSTALL / name).read_bytes()
    assert max(raw) < 128, f"{name}: a byte above 127 (Windows PowerShell 5.1 reads it as ANSI)"
    if sys.platform != "win32":
        # Git may convert line endings on a Windows checkout, so the committed LF is checked on the other runs
        assert b"\r" not in raw, f"{name}: a carriage return"


@pytest.mark.parametrize("name", SCREENS)
def test_xaml_is_well_formed(name):
    assert tree_of(name).tag == WPF + "Window"


@pytest.mark.parametrize("name", SCREENS)
def test_every_static_resource_is_defined_before_it_is_used(name):
    text = xaml_of(name)
    defined_at = {}
    for m in re.finditer(r'x:Key="([^"]+)"', text):
        defined_at.setdefault(m.group(1), m.start())
    late = sorted({
        m.group(1) for m in re.finditer(r"\{StaticResource ([A-Za-z0-9_]+)\}", text)
        if m.group(1) not in defined_at or defined_at[m.group(1)] > m.start()
    })
    assert not late, f"{name}: StaticResource used before (or without) its definition: {late}"


@pytest.mark.parametrize("name", SCREENS)
def test_names_are_unique_and_the_script_only_looks_up_names_that_exist(name):
    names = names_outside_templates(tree_of(name))
    twice = sorted({n for n in names if names.count(n) > 1})
    assert not twice, f"{name}: x:Name used more than once: {twice}"
    wanted = set(re.findall(r"Find-El\s+['\"]([A-Za-z_][A-Za-z0-9_]*)['\"]", script(name)))
    missing = sorted(wanted - set(names))
    assert not missing, f"{name}: Find-El names that are not in the XAML: {missing}"


@pytest.mark.parametrize("name", SCREENS)
def test_template_triggers_and_storyboards_point_at_parts_of_their_own_template(name):
    bad = []
    for template in tree_of(name).iter():
        if template.tag not in TEMPLATES:
            continue
        parts = {el.get(X + "Name") for el in template.iter() if el.get(X + "Name")}
        for el in template.iter():
            for attr in ("TargetName", "Storyboard.TargetName", "SourceName"):
                target = el.get(attr)
                if target and target not in parts:
                    bad.append(f"{attr}={target}")
    assert not bad, f"{name}: a template names a part it does not have: {sorted(set(bad))}"


@pytest.mark.parametrize("name", SCREENS)
def test_text_sizes_come_from_the_scale(name):
    text = xaml_of(name)
    sizes = re.findall(r'\bFontSize="([0-9.]+)"', text) + re.findall(r'Property="FontSize" Value="([0-9.]+)"', text)
    off = sorted({s for s in sizes if float(s) not in FONT_SCALE}, key=float)
    assert not off, f"{name}: font sizes off the scale {sorted(FONT_SCALE)}: {off}"


@pytest.mark.parametrize("name", SCREENS)
def test_no_retired_style_is_left(name):
    text = script(name)
    left = [key for key in RETIRED if re.search(r"(?<![A-Za-z0-9_])" + key + r"(?![A-Za-z0-9_])", text)]
    assert not left, f"{name}: retired styles still named: {left}"


@pytest.mark.parametrize("name", SCREENS)
def test_every_button_wears_a_style_that_exists(name):
    root = tree_of(name)
    keys = {el.get(X + "Key") for el in root.iter() if el.get(X + "Key")}
    bare = []
    for button in root.iter(WPF + "Button"):
        style = re.fullmatch(r"\{StaticResource ([A-Za-z0-9_]+)\}", button.get("Style", ""))
        if not style or style.group(1) not in keys:
            bare.append(button.get(X + "Name") or button.get("Content") or "?")
    assert not bare, f"{name}: buttons without a style from this window's resources: {bare}"


@pytest.mark.parametrize("name", SCREENS)
def test_glow_is_rare(name):
    glows = [
        el for el in tree_of(name).iter(WPF + "DropShadowEffect")
        if el.get("ShadowDepth") == "0" and not re.fullmatch(r"#(?:FF)?0[0-9A-Fa-f]{5}", el.get("Color", ""))
    ]
    assert len(glows) <= MAX_COLOURED_GLOWS, f"{name}: {len(glows)} coloured glows (at most {MAX_COLOURED_GLOWS})"

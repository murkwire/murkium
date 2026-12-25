#!/usr/bin/env python3
"""Change Chromium branding in most places to Murkium, or something else"""
import hashlib
import json
import os
import re
import sys
from pathlib import Path

mode, src = sys.argv[1], Path(sys.argv[2])
branding = Path(__file__).resolve().parent.parent / 'branding'
overlay = branding / 'overlay'
orig = src / '.murkium-brand/orig'
state = src / '.murkium-brand/state.json'

CHROMIUM = re.compile(r'Chromium(?! ?OS| Authors|<ph name="END_LINK_CHROMIUM")(?=[^>]*<)')

STRINGS = {
    'chrome/app/chromium_strings.grd': 'chrome/app/resources/chromium_strings_*.xtb',
    'components/components_chromium_strings.grd': 'components/strings/components_chromium_strings_*.xtb',
}
SETTINGS = 'chrome/app/settings_chromium_strings.grdp'  # included by the first one
BRANDING = 'chrome/app/theme/chromium/BRANDING'
FIRST_RUN = 'chrome/browser/ui/webui/ungoogled_first_run.h'
ICON_SETS = [  # these have the logo drawn inside the page code
    'ui/webui/resources/cr_elements/icons.html.ts',
    'chrome/browser/resources/settings/icons.html.ts',
    'chrome/browser/resources/webui_browser/icons.html.ts',
]


class Defines(dict):
    __contains__ = lambda self, key: True
    __missing__ = lambda self, key: False


def files(folder):
    return [p.relative_to(folder) for p in folder.rglob('*') if p.is_file()]


def write(path, data):
    """Replace a source file, keeping the original."""
    if (src / path).read_bytes() != data:
        if not (orig / path).exists():
            (orig / path).parent.mkdir(parents=True, exist_ok=True)
            (src / path).replace(orig / path)
        (src / path).write_bytes(data)


def edit(path, change):
    write(path, change((src / path).read_text(encoding='utf-8')).encode())


def message_ids(grd):
    from grit import grd_reader
    root = grd_reader.Parse(str(src / grd), defines=Defines(), target_platform='linux',
                            skip_validation_checks=True)
    return [n.GetCliques()[0].GetId() for n in root.Preorder() if n.name == 'message' and n.GetCliques()]


def brand():
    def rename(text):
        return CHROMIUM.sub('Murkium', text)

    def product(text):
        text, names = re.subn(r'(?m)^(PRODUCT_\w+=)Chromium', r'\1Murkium', text)
        text, companies = re.subn(r'(?m)^(COMPANY_\w+=).*', r'\1Murkwire', text)
        assert (names, companies) == (4, 2), f'{BRANDING} has changed upstream'
        return text

    def first_run(text):
        page = (branding / 'first-run.html').read_text(encoding='utf-8')
        text, pages = re.subn(r'(?s)R"\(.*?\n\)";', lambda _: f'R"html({page})html";', text)
        assert pages == 1, f'{FIRST_RUN} has changed upstream'
        return text

    def icon_set(text):
        logo = (branding / 'murkium.svg').read_text(encoding='utf-8')
        move = re.search(r'<g transform="[^"]+">', logo)[0]
        paths = ''.join(f'<path d="{d}"></path>' for d in re.findall(r'<path d="([^"]+)"', logo))
        icon = f'<g id="chrome-product" viewBox="-14 -14 172 172">{move}{paths}</g></g>'
        text, icons = re.subn(r'(?s)<g id="chrome-product".*?</g>', icon, text)
        assert icons == 2, 'The page icons have changed upstream'
        return text

    old = {grd: message_ids(grd) for grd in STRINGS}
    for path in [*STRINGS, SETTINGS]:
        edit(path, rename)
    for grd, translations in STRINGS.items():
        # A translation is found by an id made from its English text, so update the ids too
        new_id = {a: b for a, b in zip(old[grd], message_ids(grd), strict=True) if a != b}

        def translate(match):
            text, key = match[0], match[1]
            return rename(text.replace(key, new_id[key], 1)) if key in new_id else text

        for xtb in src.glob(translations):
            edit(xtb.relative_to(src), lambda text: re.sub(r'(?s)<translation id="(\d+)".*?</translation>', translate, text))

    # Not translated, so done after the ids are matched up
    edit('chrome/app/chromium_strings.grd', lambda text: re.sub(r'(?m)^( *)The Chromium Authors$', r'\1Murkwire', text))
    edit(BRANDING, product)
    edit(FIRST_RUN, first_run)
    for path in ICON_SETS:
        edit(path, icon_set)
    for icon in files(overlay):
        write(icon, (overlay / icon).read_bytes())


def keep_timestamps():
    before = json.loads(state.read_text()) if state.exists() else {}
    after = {}
    for path in {*before, *map(str, files(orig))}:
        digest = hashlib.sha256((src / path).read_bytes()).hexdigest()
        if before.get(path, [None])[0] == digest:
            os.utime(src / path, ns=(before[path][1],) * 2)
        else:
            os.utime(src / path)
        after[path] = [digest, (src / path).stat().st_mtime_ns]
    state.parent.mkdir(exist_ok=True)
    state.write_text(json.dumps(after))


assert mode in ('off', 'on', 'vanilla'), __doc__
for path in files(orig):
    (orig / path).replace(src / path)
if mode == 'on':
    sys.path.insert(0, str(src / 'tools/grit'))
    brand()
if mode != 'off':
    keep_timestamps()
    print('Branding:', 'Murkium' if mode == 'on' else 'none')

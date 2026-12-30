"""CC HomeLayout USB companion. No write is attempted without confirmation."""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def check(test, reason):
    if not test:
        raise ValueError(reason)


def validate(rows):
    check(isinstance(rows, list) and len(rows) >= 2, "Expected Dock and pages")
    ids = set()

    def app(value):
        check(isinstance(value, str) and re.fullmatch(r'[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+', value), "Unsupported app identifier")
        check(value not in ids, "Duplicate icon: " + value)
        ids.add(value)

    for i, row in enumerate(rows):
        check(isinstance(row, list) and (0 if i == 0 else 1) <= len(row) <= (4 if i == 0 else 24), "Unsupported page size")
        for item in row:
            if isinstance(item, str):
                app(item)
                continue
            check(isinstance(item, list) and len(item) >= 2 and isinstance(item[0], str) and item[0].strip(), "Invalid folder")
            for page in (item[1:] if isinstance(item[1], list) else [item[1:]]):
                check(isinstance(page, list) and 1 <= len(page) <= 9, "Invalid folder page")
                for value in page:
                    app(value)
    return ids


def convert(state):
    def icon(obj):
        check(isinstance(obj, dict), "Gaps and special items are unsupported")
        if 'iconLists' in obj:
            pages = [[icon(child) for child in page] for page in obj['iconLists']]
            return [obj['displayName']] + (pages[0] if len(pages) == 1 else pages)
        check('bundleIdentifier' in obj and not any('widget' in k.lower() for k in obj), "Unsupported widget or web clip")
        return obj['bundleIdentifier']
    rows = [[icon(item) for item in row] for row in state]
    validate(rows)
    return rows


def read():
    raw = subprocess.check_output(['pymobiledevice3', 'springboard', 'state', 'get'])
    return convert(json.loads(raw))


def capture():
    rows = read()
    path = Path(tempfile.mkdtemp(prefix='CC-Backup-', dir=str(Path.cwd()))) / 'Original.json'
    path.write_text(json.dumps(rows, indent=2))
    print('Layout backup saved to', path)
    return rows


def apply(path):
    cfg = shutil.which('cfgutil') or '/Applications/Apple Configurator.app/Contents/MacOS/cfgutil'
    devices = subprocess.check_output([cfg, 'list'], text=True)
    ecids = re.findall(r'ECID:\s*(0x[0-9a-fA-F]+)', devices, flags=re.I)
    check(len(ecids) == 1, "Connect exactly one trusted iPhone over USB")
    print(devices)
    target = Path(path).resolve()
    plan = json.loads(target.read_text())
    ids = validate(plan)
    original = capture()
    check(ids == validate(original), "App list differs from phone. Start with a fresh backup and keep every icon.")
    if plan == original:
        print("Already in this layout.")
        return
    print(json.dumps(plan, indent=2))
    print("This will rearrange the connected phone. Gaps and widget positions may be lost.")
    check(input("Type APPLY to continue: ") == "APPLY", "Cancelled")
    with tempfile.TemporaryDirectory() as folder:
        safe = Path(folder) / 'layout.json'
        safe.write_text(json.dumps(plan))
        subprocess.run([cfg, '-e', ecids[0], 'set-icon-layout', str(safe)], check=True)
    print("Command finished. Inspect your phone for changes.")
    check(read() == plan, "Readback differs. Check your phone and keep the original backup.")
    print("Verified layout order.")


if __name__ == '__main__':
    os.umask(0o077)
    try:
        if sys.argv[1:] == ['backup']:
            capture()
        elif len(sys.argv) == 3 and sys.argv[1] == 'apply':
            apply(sys.argv[2])
        else:
            sys.exit("Usage: python3 homelayout.py backup | apply FILE.json")
    except (OSError, subprocess.CalledProcessError, ValueError, KeyError, TypeError, EOFError) as error:
        sys.exit("Stopped: " + str(error))

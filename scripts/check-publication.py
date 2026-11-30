#!/usr/bin/env python3
"""Check a release tree before uploading; this is a guard, not a secret scanner."""
import os, pathlib, re, sys
root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent).resolve()
allowed = {
    'README.md', '.gitignore', 'scripts/setup.sh', 'scripts/Launch.command',
    'scripts/fetch-ubuntu.py', 'scripts/check-publication.py',
}
# The three-digit model prefix and 16-digit ID are characteristic of the
# HAROGIC calibration files used by this project. Do not display matches.
calibration_id = re.compile(r'(?<![0-9a-f])[0-9]{3}_[0-9a-f]{16}(?![0-9a-f])', re.I)
private_key = re.compile('-----BEGIN ' + r'(?:RSA |EC |OPENSSH )?' + 'PRIVATE KEY-----')
# An attached device may expose a bare ID in logs or prose without the
# calibration filename prefix. Derive it locally; never print the identifier.
cal_dirs = list(pathlib.Path('/Volumes').glob('*/CalFile'))
extra_dir = os.environ.get('SASTUDIO_CALIBRATION_DIR')
if extra_dir:
    cal_dirs.append(pathlib.Path(extra_dir))
local_device_ids = set()
cal_name = re.compile(r'^[0-9]{3}_([0-9a-f]{16})_rfacal[.]txt$', re.I)
for directory in cal_dirs:
    try:
        for candidate in directory.iterdir():
            match = cal_name.match(candidate.name)
            if match:
                local_device_ids.add(match.group(1).lower())
    except (OSError, NotADirectoryError):
        pass
errors = []
for path in root.rglob('*'):
    if '.git' in path.relative_to(root).parts:
        continue
    relative = path.relative_to(root).as_posix()
    if path.is_symlink():
        errors.append((relative, 'symbolic link is not allowed'))
    elif path.is_file():
        if relative not in allowed:
            errors.append((relative, 'file is not on the publication allowlist'))
            continue
        try:
            data = path.read_text(encoding='utf-8')
        except (UnicodeError, OSError):
            errors.append((relative, 'not readable UTF-8 text'))
            continue
        if calibration_id.search(data):
            errors.append((relative, 'possible device-specific calibration identifier'))
        if any(uid in data.lower() or uid in relative.lower() for uid in local_device_ids):
            errors.append((relative, 'identifier from a locally connected calibration drive'))
        if private_key.search(data):
            errors.append((relative, 'possible private key'))
missing = sorted(name for name in allowed if not (root / name).is_file())
for name in missing: errors.append((name, 'required file missing'))
if errors:
    for name, reason in errors: print(f'BLOCKED: {name}: {reason}', file=sys.stderr)
    sys.exit(1)
print(f'OK: {len(allowed)} allowed text files; no calibration filename pattern or private key detected.')
print('A connected calibration drive was checked.' if local_device_ids else 'No connected calibration identifier was available for comparison.')
print('Review content manually too; this check cannot detect every sensitive value.')

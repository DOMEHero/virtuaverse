#!/usr/bin/env python3
"""Install selected VirtuaVerse components on Linux."""

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import stat
import tempfile

SOURCE = Path(__file__).resolve().parent


def install(path, data, mode=0o644):
    if path.is_symlink():
        raise SystemExit(f"Refusing to replace symlink: {path}")
    exists = path.exists()
    if exists:
        if not path.is_file():
            raise SystemExit(f"Expected a file: {path}")
        if path.read_bytes() == data and stat.S_IMODE(path.stat().st_mode) == mode:
            return

    print("Update" if exists else "Install", path)
    if args.dry_run:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    if exists:
        with tempfile.NamedTemporaryFile(dir=path.parent, prefix=path.name + ".bak-", delete=False) as backup:
            shutil.copy2(path, backup.name)
            print("Backup", backup.name)

    with tempfile.TemporaryDirectory(dir=path.parent) as temp:
        staged = Path(temp) / path.name
        staged.write_bytes(data)
        staged.chmod(mode)
        staged.replace(path)


def edit(path, transform):
    current = path.read_text() if path.exists() else ""
    mode = stat.S_IMODE(path.stat().st_mode) if path.exists() else 0o644
    install(path, transform(current).encode(), mode)


def desktop():
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    files = json.loads((SOURCE / "desktop.json").read_text())
    if args.bash:
        files["virtuaverse/bashrc"] = "Bash/bashrc"
        files["virtuaverse/bash_aliases"] = "Bash/bash_aliases"
    for target, source in files.items():
        mode = 0o755 if target.endswith(".sh") else 0o644
        install(config / target, (SOURCE / source).read_bytes(), mode)

    if args.bash:
        lines = [
            'source "${XDG_CONFIG_HOME:-$HOME/.config}/virtuaverse/bashrc"',
            'source "${XDG_CONFIG_HOME:-$HOME/.config}/virtuaverse/bash_aliases"',
        ]
        def add_prompt(text):
            missing = [line for line in lines if line not in text.splitlines()]
            return text + "\n" + "\n".join(missing) + "\n" if missing else text
        edit(Path.home() / ".bashrc", add_prompt)

    if args.mpd:
        settings = """music_directory "~/Music"
bind_to_address "127.0.0.1"
port "6601"
db_file "~/.mpd-virtuaverse.db"
"""
        install(config / "mpd/mpd.conf", (settings + (SOURCE / "mpd/outputs.conf").read_text()).encode())


def theme(source, target):
    for file in sorted(source.rglob("*")):
        if file.is_file():
            install(target / file.relative_to(source), file.read_bytes())


def system():
    root = args.root
    if args.sddm:
        theme(SOURCE / "sddm", root / "usr/share/sddm/themes/virtuaverse")
        install(root / "etc/sddm.conf.d/90-virtuaverse.conf", b"[Theme]\nCurrent=virtuaverse\n")
    if args.grub:
        defaults = root / "etc/default/grub"
        if not defaults.is_file():
            raise SystemExit(f"Missing GRUB defaults: {defaults}")
        folder = args.grub_dir
        if not folder:
            candidates = [name for name in ("grub", "grub2") if (root / "boot" / name).is_dir()]
            if len(candidates) != 1:
                raise SystemExit("Specify --grub-dir grub or --grub-dir grub2.")
            folder = candidates[0]
        target = Path("boot") / folder / "themes/virtuaverse"
        theme(SOURCE / "grub/themes/virtuaverse", root / target)
        setting = f'GRUB_THEME="/{target}/theme.txt"'
        def select_theme(text):
            pattern = r"(?m)^[ \t]*(?:export[ \t]+)?GRUB_THEME=.*$"
            if re.search(pattern, text):
                return re.sub(pattern, setting, text)
            return text + "\n" + setting + "\n"
        edit(defaults, select_theme)
        print("Regenerate the GRUB menu using your distribution's command.")


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("scope", choices=["desktop", "system"])
parser.add_argument("--dry-run", action="store_true")
parser.add_argument("--bash", action="store_true", help="source the prompt and aliases from ~/.bashrc")
parser.add_argument("--mpd", action="store_true", help="configure the user MPD service on port 6601")
parser.add_argument("--sddm", action="store_true", help="install and select the Qt 6 theme")
parser.add_argument("--grub", action="store_true", help="install and select the GRUB theme")
parser.add_argument("--grub-dir", choices=["grub", "grub2"], help="theme directory under /boot")
parser.add_argument("--root", type=Path, default=Path("/"), help="staging root for system files")
args = parser.parse_args()
if args.scope == "desktop":
    if args.sddm or args.grub or args.grub_dir or args.root != Path("/"):
        parser.error("System options require the system scope.")
    if os.geteuid() == 0 and not args.dry_run:
        parser.error("Run desktop as your regular user.")
    desktop()
else:
    if args.bash or args.mpd or not (args.sddm or args.grub):
        parser.error("Choose --sddm and/or --grub for the system scope.")
    system()

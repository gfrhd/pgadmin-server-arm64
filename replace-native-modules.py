#!/usr/bin/env python3
"""Replace the x86-64 Python modules in an unpacked pgadmin4-server package
with the same versions built for the machine this runs on.

usage: replace-native-modules.py PACKAGE_ROOT STAGING_DIR
PIP may name the pip command (default: "python3 -m pip").
"""
import csv, os, pathlib, re, shlex, shutil, subprocess, sys

root, stage = map(pathlib.Path, sys.argv[1:3])
site = next((root / "usr/pgadmin4/venv/lib").glob("python3.*/site-packages"))
machine = {"aarch64": 183, "armv7l": 40, "x86_64": 62}[os.uname().machine]


def elf_machine(path):
    if path.is_symlink() or not path.is_file():
        return None
    with open(path, "rb") as f:
        head = f.read(20)
    return int.from_bytes(head[18:20], "little") if head[:4] == b"\x7fELF" else None


native = {}
for info in sorted(site.glob("*.dist-info")):
    with open(info / "RECORD", newline="") as f:
        files = [site / row[0] for row in csv.reader(f) if row]
    if any(elf_machine(p) not in (None, machine) for p in files):
        meta = (info / "METADATA").read_text(encoding="utf-8")
        name = re.search(r"^Name: (.+)$", meta, re.M)[1].strip()
        version = re.search(r"^Version: (.+)$", meta, re.M)[1].strip()
        native[f"{name}=={version}"] = (info, files)

if not native:
    sys.exit("no foreign native modules found - package layout changed?")
print("replacing:", *native, sep="\n  ", flush=True)

pip = shlex.split(os.environ.get("PIP", "python3 -m pip"))
subprocess.run([*pip, "install", "--no-deps", "--no-compile", "--no-cache-dir",
                "--target", str(stage), *native], check=True)

for info, files in native.values():
    for p in files:
        # leave console scripts (../../../bin/x) alone, they are pure Python
        if site in pathlib.Path(os.path.normpath(p)).parents and p.is_file():
            p.unlink()
    shutil.rmtree(info)
shutil.rmtree(stage / "bin", ignore_errors=True)
shutil.copytree(stage, site, dirs_exist_ok=True)

bad = [p for p in root.rglob("*") if elf_machine(p) not in (None, machine)]
if bad:
    sys.exit("foreign binaries left:\n" + "\n".join(map(str, bad)))

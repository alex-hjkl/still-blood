"""Run Still against working copies, without editing the checkouts."""
from pathlib import Path
import json
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LIBRARIES = ("mpv", "subsonic", "media-controls")


def workspace(tmp, libraries):
    app = tmp / "still"
    app.mkdir()
    shutil.copytree(ROOT / "src", app / "src")
    manifest = (ROOT / "package.blood").read_text()
    pin = re.search(r'toolchain: "[^"]+"', manifest)[0]
    manifest, grants = manifest.replace(pin, "").split("grants:", 1)
    for name in libraries:
        source = ROOT.parent / f"blood-{name}"
        if not (source / "package.blood").exists():
            sys.exit(f"Missing sibling checkout: {source}")
        dest = tmp / name
        dest.mkdir()
        shutil.copy2(source / "package.blood", dest)
        if name == "media-controls":
            package = dest / "package.blood"
            if "artwork_bytes:" in (source / "src/media.blood").read_text():
                for adapter in (ROOT / "scripts/media").glob("*.blood"):
                    shutil.copy2(adapter, app / "src")
            grants = re.sub(r' Grant \{ via: \["media", "bus"\].*\n', '', grants)
            package.write_text(package.read_text().replace(pin, ""))
            shutil.copytree(source / "native", dest / "native")
        if name in ("mpv", "media-controls"):
            shutil.copytree(source / "src", dest / "src", ignore=shutil.ignore_patterns("*_tests.blood"))
        else:
            for path in source.glob("*.blood"):
                if path.name != "workspace.blood" and not path.name.endswith("_tests.blood"):
                    shutil.copy2(path, dest)
        manifest, count = re.subn(
            rf'\.Git \{{ url: "https://github.com/alex-hjkl/blood-{name}\.git", rev: "[0-9a-f]+" \}}',
            f'.Path {{ path: "../{name}" }}', manifest)
        if count != 1:
            sys.exit(f"Expected one pinned {name} dependency")
    (app / "package.blood").write_text(manifest.rstrip() + "\n}\n")
    members = json.dumps(["still", *libraries])
    (tmp / "workspace.blood").write_text(
        'Workspace { members: ' + members + '\n ' + pin + '\n grants:' + grants)


args = sys.argv[1:]
if not args or args[0] not in ("dev", "test", "probe", *LIBRARIES):
    sys.exit("Usage: just local [dev|test] [mpv|subsonic|media-controls] [arguments...]")
action = args.pop(0) if args[0] in ("dev", "test", "probe") else "dev"
if action == "probe" and args:
    sys.exit("The native probe takes no arguments")
libs = [args.pop(0)] if action != "probe" and args and args[0] in LIBRARIES else LIBRARIES
print(f"Local libraries: {', '.join(libs)}", flush=True)

with tempfile.TemporaryDirectory(prefix="still-workspace-") as directory:
    tmp = Path(directory)
    workspace(tmp, libs)
    subprocess.run(["blood", "pkg", "lock"], cwd=tmp, check=True)
    if action == "probe":
        native = tmp / "media-controls/native"
        (native / "apple.m").rename(native / "adapter.inc")
        shutil.copy2(ROOT / "scripts/probe/apple.m", native)
        shutil.copy2(ROOT / "scripts/probe/probe_tests.blood", tmp / "still/src")
        args = ["blood", "test", "--tag", "probe", "--timeout", "20", "--show-output"]
        cwd = tmp
    elif action == "test":
        subprocess.run(["blood", "check"], cwd=tmp, check=True)
        args = ["blood", "test", "--timeout", "30", *args]
        cwd = tmp
    else:
        binary = tmp / "StillBlood"
        subprocess.run(["blood", "build", "--dev", "still.main", "-o", binary], cwd=tmp, check=True)
        args = [binary, *args]
        cwd = ROOT
    sys.exit(subprocess.call(args, cwd=cwd))

"""Run Still against working copies, without editing any of the three checkouts."""
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def workspace(tmp):
    app = tmp / "still"
    app.mkdir()
    shutil.copytree(ROOT / "src", app / "src")
    manifest = (ROOT / "package.blood").read_text()
    pin = re.search(r'toolchain: "[^"]+"', manifest)[0]
    manifest, grants = manifest.replace(pin, "").split("grants:", 1)
    for name in ("mpv", "subsonic"):
        source = ROOT.parent / f"blood-{name}"
        if not (source / "package.blood").exists():
            sys.exit(f"Missing sibling checkout: {source}")
        dest = tmp / name
        dest.mkdir()
        shutil.copy2(source / "package.blood", dest)
        if name == "mpv":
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
    (tmp / "workspace.blood").write_text(
        'Workspace { members: ["still", "mpv", "subsonic"]\n ' + pin + '\n grants:' + grants)


with tempfile.TemporaryDirectory(prefix="still-workspace-") as directory:
    tmp = Path(directory)
    workspace(tmp)
    subprocess.run(["blood", "pkg", "lock"], cwd=tmp, check=True)
    if sys.argv[1] == "test":
        subprocess.run(["blood", "check"], cwd=tmp, check=True)
        args = ["blood", "test", "--timeout", "30", *sys.argv[2:]]
        cwd = tmp
    else:
        binary = tmp / "StillBlood"
        subprocess.run(["blood", "build", "--dev", "still.main", "-o", binary], cwd=tmp, check=True)
        args = [binary, *sys.argv[2:]]
        cwd = ROOT
    sys.exit(subprocess.call(args, cwd=cwd))

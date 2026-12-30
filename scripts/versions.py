"""Check offline, or stage the latest published libraries and test before applying."""
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LIBS = ("mpv", "subsonic", "media-controls")
FILES = ("package.blood", "package.lock", "README.md")


def check(root):
    manifest, lock, readme = [(root / f).read_text() for f in FILES]
    for name in LIBS:
        package = "media" if name == "media-controls" else name
        block = next(b for b in lock.split("LockedDep {") if f'name: "{package}"' in b)
        version = re.search(r'version: "([^"]+)"', block)[1]
        sha = re.search(r'commit: "([a-f0-9]{40})"', block)[1]
        if f'blood-{name}.git", rev: "{sha}"' not in manifest or f"blood-{name} {version}" not in readme:
            sys.exit(f"{name} version mismatch between manifest, lock and README")
        print(f"{name} {version} ({sha[:12]})")


def latest(name):
    repo = f"alex-hjkl/blood-{name}"
    tag = subprocess.check_output(["gh", "release", "view", "-R", repo, "--json", "tagName",
                                   "--jq", ".tagName"], text=True).strip()
    if not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
        sys.exit(f"Unexpected release tag for {repo}: {tag}")
    ref = f"refs/tags/{tag}"
    refs = subprocess.check_output(["git", "ls-remote", "--exit-code", f"https://github.com/{repo}.git",
                                    ref, ref + "^{}"], text=True)
    by_ref = {r: sha for sha, r in (line.split() for line in refs.splitlines())}
    return tag[1:], by_ref.get(ref + "^{}") or by_ref[ref]


def update(tmp):
    before = {f: (ROOT / f).read_text() for f in FILES}
    manifest, readme = before["package.blood"], before["README.md"]
    for name in LIBS:
        version, sha = latest(name)
        manifest, n = re.subn(rf'(blood-{name}\.git", rev: ")[a-f0-9]{{40}}"', rf'\g<1>{sha}"', manifest)
        readme, m = re.subn(rf'blood-{name} \d+\.\d+\.\d+', f'blood-{name} {version}', readme)
        if n != 1 or m != 1:
            sys.exit(f"Expected a single {name} pin and README version")
    if manifest == before["package.blood"] and readme == before["README.md"]:
        print("Already up to date")
        return
    (tmp / "package.blood").write_text(manifest)
    (tmp / "README.md").write_text(readme)
    shutil.copy2(ROOT / "package.lock", tmp)
    shutil.copytree(ROOT / "src", tmp / "src")
    subprocess.run(["blood", "pkg", "lock"], cwd=tmp, check=True)
    check(tmp)
    for args in (["check"], ["lint"], ["test", "--timeout", "30"]):
        subprocess.run(["blood", *args], cwd=tmp, check=True)
    if any((ROOT / f).read_text() != before[f] for f in FILES):
        sys.exit("Files changed during verification. Run again.")
    for f in FILES:
        shutil.copyfile(tmp / f, ROOT / f)


if __name__ == "__main__":
    check(ROOT)
    if sys.argv[1:] == ["update"]:
        with tempfile.TemporaryDirectory() as directory:
            update(Path(directory))

"""Uploads each game's sounds.ogg and music.ogg to YOUR Roblox account and writes the two ids into the game.

  1. create.roblox.com > Open Cloud > API keys: make a key with the Assets API, Read + Write.
  2. In PowerShell:  $env:ROBLOX_API_KEY = "<the key>"
  3. python kit/foundry/upload.py --user <your Roblox user id> [--dry] [slug ...]     (--group <id> for a group)

No slug means all 11 games (22 uploads). A game that already has its ids is skipped. The key is only read from the
environment, never printed or saved. API: https://create.roblox.com/docs/cloud/guides/usage-assets
"""
import json, os, re, shutil, subprocess, sys, time, urllib.error, urllib.request, uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "games"
API = os.environ.get("ROBLOX_ASSETS_URL", "https://apis.roblox.com/assets/v1")
LINE = re.compile(r"return \{ id = (\d+), musicId = (\d+),")


def call(url, key, body=None, kind=None):
    req = urllib.request.Request(url, data=body, headers={"x-api-key": key, **({"Content-Type": kind} if kind else {})})
    try:
        with urllib.request.urlopen(req, timeout=60 if body else 15) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        raise SystemExit(f"Roblox answered {e.code}: {e.read()[:400].decode(errors='replace')}")


def upload(path, name, owner, key):
    ask = {"assetType": "Audio", "displayName": name[:50], "description": "Original game audio", "creationContext": {"creator": owner}}
    b = uuid.uuid4().hex
    body = (
        f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(ask)}\r\n'
        f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\nContent-Type: audio/ogg\r\n\r\n'
    ).encode() + path.read_bytes() + f"\r\n--{b}--\r\n".encode()
    op = call(f"{API}/assets", key, body, f"multipart/form-data; boundary={b}")
    for _ in range(40):
        if op.get("done"):
            break
        time.sleep(2)
        op = call(f"{API}/{op['path']}", key)
    got = op.get("response") or {}
    if not got.get("assetId"):
        raise SystemExit(f"{name}: no id came back: {json.dumps(op)[:400]}")
    return int(got["assetId"]), (got.get("moderationResult") or {}).get("moderationState", "?")


def rebuild(slug):
    rojo = shutil.which("rojo") or str(Path.home() / ".rokit/bin/rojo.exe")
    subprocess.run([rojo, "build", "default.project.json", "-o", f"build/{slug}.rbxl"], cwd=ROOT / slug, check=True, capture_output=True, timeout=60)


def main():
    args = sys.argv[1:]
    dry = "--dry" in args
    owner, slugs = None, []
    it = iter(a for a in args if a != "--dry")
    for a in it:
        if a in ("--user", "--group"):
            owner = {a[2:] + "Id": str(int(next(it)))}
        else:
            slugs.append(a)
    key = os.environ.get("ROBLOX_API_KEY", "")
    if not dry and not (owner and key):
        raise SystemExit(__doc__)
    for slug in slugs or sorted(p.parents[2].name for p in ROOT.glob("*/assets/audio/sounds.ogg")):
        sheet = ROOT / slug / "src/client/Kit/SoundSheet.luau"
        text = sheet.read_text(encoding="utf-8")
        ids = [int(x) for x in LINE.search(text).groups()]
        for i, part in enumerate(("sounds", "music")):
            f = ROOT / slug / f"assets/audio/{part}.ogg"
            if ids[i]:
                print(f"{slug} {part}: already {ids[i]}")
            elif dry:
                print(f"{slug} {part}: would upload {f.stat().st_size / 1e6:.1f} MB")
            else:
                ids[i], state = upload(f, f"{slug.replace('-', ' ').title()} {part}", owner, key)
                # written after each file, so a stop half-way never uploads the same file twice
                text = LINE.sub(f"return {{ id = {ids[0]}, musicId = {ids[1]},", text)
                sheet.write_text(text, encoding="utf-8", newline="\n")
                print(f"{slug} {part}: {ids[i]} ({state})")
        if not dry:
            rebuild(slug)


if __name__ == "__main__":
    main()

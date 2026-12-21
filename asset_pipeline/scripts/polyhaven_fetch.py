"""Download CC0 textures, HDRIs and models from Poly Haven (https://polyhaven.com, all assets CC0).
Replaces the Poly Haven part of blender-mcp without a GUI Blender or an MCP server.
  python polyhaven_fetch.py search forest_ground --type textures
  python polyhaven_fetch.py get forest_leaves_02 --res 1k --out ../cache/polyhaven
  python polyhaven_fetch.py get kloofendal_43d_clear --type hdris --res 1k
Needs network access to api.polyhaven.com and dl.polyhaven.org (blocked in the default cloud sandbox:
add both hosts to the environment's allowed hosts). Poly Haven asks API users for a descriptive User-Agent.
Downloads go to a cache outside the Godot project; copy only what a scene uses into res://.
"""
import argparse, json, os, sys, urllib.request

API = "https://api.polyhaven.com"
UA = {"User-Agent": "StillHere-asset-pipeline/1.0 (game dev; CC0 asset fetch)"}


def get_json(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
        return json.load(r)


def download(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if os.path.exists(path):
        return path
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=300) as r, open(path, "wb") as f:
        while chunk := r.read(1 << 20):
            f.write(chunk)
    return path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["search", "get"]); ap.add_argument("query")
    ap.add_argument("--type", default="textures", choices=["textures", "hdris", "models"])
    ap.add_argument("--res", default="1k"); ap.add_argument("--fmt", default="")
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "cache", "polyhaven"))
    a = ap.parse_args()
    if a.cmd == "search":
        assets = get_json(f"{API}/assets?t={a.type}")
        q = a.query.lower()
        hits = [(k, v["name"], ",".join(v.get("categories", []))) for k, v in assets.items()
                if q in k or q in v["name"].lower() or any(q in t for t in v.get("tags", []) + v.get("categories", []))]
        for k, n, c in hits[:40]:
            print(f"{k:32s} {n:30s} {c}")
        print(len(hits), "matches")
        return
    files = get_json(f"{API}/files/{a.query}")
    info = get_json(f"{API}/info/{a.query}")
    dest = os.path.join(a.out, a.query); got = []
    if info.get("type") == 0 or a.type == "hdris":  # HDRI
        fmt = a.fmt or "hdr"
        got.append(download(files["hdri"][a.res][fmt]["url"], os.path.join(dest, f"{a.query}_{a.res}.{fmt}")))
    elif info.get("type") == 1 or a.type == "textures":  # texture set: one image per map
        fmt = a.fmt or "png"
        for mapname, by_res in files.items():
            if mapname in ("blend", "gltf", "mtlx") or a.res not in by_res or fmt not in by_res[a.res]:
                continue
            u = by_res[a.res][fmt]["url"]
            got.append(download(u, os.path.join(dest, os.path.basename(u))))
    else:  # model: glTF with its textures
        g = files["gltf"][a.res]["gltf"]
        got.append(download(g["url"], os.path.join(dest, os.path.basename(g["url"]))))
        for rel, inc in g.get("include", {}).items():
            got.append(download(inc["url"], os.path.join(dest, rel)))
    json.dump({"id": a.query, "license": "CC0", "source": f"https://polyhaven.com/a/{a.query}", "files": got},
              open(os.path.join(dest, "LICENSE_CC0.json"), "w"), indent=1)
    print("\n".join(got))


if __name__ == "__main__":
    sys.exit(main())

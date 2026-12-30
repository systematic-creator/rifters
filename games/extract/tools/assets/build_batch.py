"""Builds the procedural Rifters batch.

blender -b --python games/extract/tools/assets/build_batch.py -- <out dir> [--no-render]
Writes <out>/upload (FBX and palette), <out>/obj, <out>/tiles and <out>/batch.json.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import meshkit, generators, render

args = sys.argv[sys.argv.index("--") + 1:]
out = os.path.abspath(args[0])
for d in ("upload", "obj", "tiles"):
    os.makedirs(os.path.join(out, d), exist_ok=True)
meshkit.clear()
pal = os.path.join(out, "upload", "img_palette_rifters.png")
meshkit.write_palette(pal)
mat = meshkit.palette_material(pal)
render.setup()
report = []
for key, label, cls, fn in generators.ASSETS:
    objs = generators.build(key, fn, mat)
    n = sum(meshkit.tris(o) for o in objs)
    assert n <= generators.BUDGET[cls], f"{key}: {n} triangles is over budget"
    meshkit.export(objs, os.path.join(out, "upload", key + ".fbx"), os.path.join(out, "obj", key + ".obj"))
    report.append({"key": key, "label": label, "class": cls, "tris": n, "budget": generators.BUDGET[cls],
                   "parts": {o.name: meshkit.tris(o) for o in objs}})
    if "--no-render" not in args:
        render.tile(objs, os.path.join(out, "tiles", key + ".png"), yaw=15 if cls in ("weapon", "material") else 30,
                    pitch=8 if cls in ("weapon", "material") else 20)
with open(os.path.join(out, "batch.json"), "w") as f:
    json.dump(report, f, indent=1)
print("BATCH", json.dumps({r["key"]: r["tris"] for r in report}))

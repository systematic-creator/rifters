"""Small low-poly mesh builder for Blender. Z is up, the front faces -Y, 1 unit = 1 stud."""
import math, random, struct, zlib
import bpy, bmesh
from mathutils import Vector, Matrix, Euler

PALETTE = [
    ("leaf_dark", "3F5A34"), ("leaf", "56753E"), ("leaf_light", "7C8F45"), ("pine", "3E5E48"),
    ("bark", "6A5643"), ("bark_dark", "4F3F31"), ("cut", "B08A5A"), ("timber", "7A5A3C"),
    ("timber_dark", "5A412B"), ("plank", "8A6844"), ("thatch", "A89058"), ("thatch_dark", "8C7646"),
    ("stone", "7D7F7A"), ("stone_dark", "62645F"), ("stone_light", "9A9B93"), ("plaster", "CFC3A3"),
    ("berry", "B8433A"), ("iron", "4A4C50"), ("steel", "B9C0C4"), ("steel_dark", "8E969C"),
    ("brass", "B08D45"), ("leather", "6B4630"), ("cord", "C2B280"), ("flint", "5C6670"),
    ("flame", "E8862E"), ("flame_core", "F5C94A"), ("ember", "A8432A"), ("shadow", "2E2620"),
]
GRID, CELL = 8, 8
INDEX = {n: i for i, (n, _) in enumerate(PALETTE)}


def write_palette(path):
    size = GRID * CELL
    rows = b""
    for y in range(size):
        row = b"\x00"
        for x in range(size):
            i = (y // CELL) * GRID + x // CELL
            row += bytes.fromhex(PALETTE[i][1] if i < len(PALETTE) else "000000")
        rows += row

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def swatch(name):
    i = INDEX[name]
    return ((i % GRID + 0.5) / GRID, 1 - (i // GRID + 0.5) / GRID)


def palette_material(path):
    m = bpy.data.materials.new("rifters_palette")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.9
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(path)
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def xform(at=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0)):
    return Matrix.LocRotScale(Vector(at), Euler([math.radians(a) for a in rot]), Vector(scale))


class Mesh:
    def __init__(self, seed=1):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.rng = random.Random(seed)

    def _take(self, src, color, m):
        vmap = {v: self.bm.verts.new(m @ v.co) for v in src.verts}
        for f in src.faces:
            nf = self.bm.faces.new([vmap[v] for v in f.verts])
            if isinstance(color, str):
                c = color
            elif isinstance(color, tuple):  # (lit, shade): lighter on faces that look up
                c = color[0] if (m.to_3x3() @ f.normal).normalized().z > 0.45 else color[1]
            else:
                c = self.rng.choice(color)
            for l in nf.loops:
                l[self.uv].uv = swatch(c)
        src.free()

    def box(self, color, at, size, rot=(0, 0, 0)):
        b = bmesh.new()
        bmesh.ops.create_cube(b, size=1)
        self._take(b, color, xform(at, size, rot))

    def cyl(self, color, at, r1, r2, h, n=6, rot=(0, 0, 0), scale=(1, 1, 1)):
        """A prism or cone whose base centre is at 'at'."""
        b = bmesh.new()
        bmesh.ops.create_cone(b, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=h,
                              matrix=Matrix.Translation((0, 0, h / 2)))
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
        self._take(b, color, xform(at, scale, rot))

    def blob(self, color, at, size, jitter=0.12, sub=1, rot=(0, 0, 0), floor=None):
        b = bmesh.new()
        bmesh.ops.create_icosphere(b, subdivisions=sub, radius=1)
        for v in b.verts:
            v.co *= 1 + self.rng.uniform(-jitter, jitter)
        m = xform(at, size, rot)
        if floor is not None:
            inv = m.inverted()
            for v in b.verts:
                w = m @ v.co
                if w.z < floor:
                    w.z = floor
                    v.co = inv @ w
        self._take(b, color, m)

    def loft(self, color, rings, n=8, turn=0.5, at=(0, 0, 0), rot=(0, 0, 0)):
        """rings: (z, rx, ry[, y]) from bottom to top, joined into a closed solid."""
        b = bmesh.new()
        loops = []
        for r in rings:
            z, rx, ry = r[:3]
            y = r[3] if len(r) > 3 else 0
            loops.append([b.verts.new((rx * math.cos(a), y + ry * math.sin(a), z))
                          for a in [(i + turn) * 2 * math.pi / n for i in range(n)]])
        for lo, hi in zip(loops, loops[1:]):
            for i in range(n):
                j = (i + 1) % n
                b.faces.new((lo[i], lo[j], hi[j], hi[i]))
        b.faces.new(loops[0][::-1])
        b.faces.new(loops[-1])
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        self._take(b, color, xform(at, (1, 1, 1), rot))

    def beam(self, color, a, b, t):
        a, b = Vector(a), Vector(b)
        d = b - a
        src = bmesh.new()
        bmesh.ops.create_cube(src, size=1)
        q = d.to_track_quat("Z", "Y")
        self._take(src, color, Matrix.LocRotScale((a + b) / 2, q, Vector((t, t, d.length))))

    def obj(self, name, mat):
        bmesh.ops.triangulate(self.bm, faces=self.bm.faces)
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        me.materials.append(mat)
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


def tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(objs, fbx, obj=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    # The loader resizes each mesh to its intended size, so the import scale does not matter.
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"},
                             apply_scale_options="FBX_SCALE_UNITS", path_mode="COPY", embed_textures=True,
                             mesh_smooth_type="FACE", bake_anim=False, add_leaf_bones=False)
    if obj:
        bpy.ops.wm.obj_export(filepath=obj, export_selected_objects=True, path_mode="STRIP")

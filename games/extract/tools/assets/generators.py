"""Procedural low-poly Rifters assets for the first batch. Each returns a list of Blender objects.

Built with the mesh kit ported from the System Lands asset tools: Z is up, the front faces
-Y, 1 unit = 1 stud, and every face maps to one swatch of the shared palette texture.
Props stand on the origin. Material pickups and weapons lie on the ground, like the
part-built loot models in shared/src/shared/LootModels.luau.
"""
import math
from meshkit import Mesh

BUDGET = {"material": 300, "weapon": 300, "prop": 300, "building": 1500}


def stone(m):
    m.blob(("stone_light", "stone"), (-0.25, 0.05, 0.3), (0.62, 0.5, 0.36), jitter=0.18, sub=1, floor=0)
    m.blob(("stone", "stone_dark"), (0.45, -0.15, 0.24), (0.45, 0.4, 0.28), jitter=0.2, sub=1, floor=0)
    m.blob(("stone_light", "stone"), (0.2, 0.35, 0.2), (0.36, 0.3, 0.22), jitter=0.2, sub=1, floor=0)


def lumber(m):
    for i, (y, z, roll) in enumerate([(-0.32, 0.16, 0), (0.32, 0.16, 0), (0.0, 0.44, 8)]):
        m.cyl(("plank", "timber"), (-1.0 + i * 0.05, y, z), 0.17, 0.15, 2.0, n=6, rot=(0, 90, roll))
        m.cyl("cut", (1.0 + i * 0.05, y, z), 0.15, 0.15, 0.02, n=6, rot=(0, 90, roll))
    for x in (-0.55, 0.55):
        m.box("cord", (x, 0.0, 0.3), (0.1, 1.05, 0.62))


def scrap_metal(m):
    m.box(("steel", "steel_dark"), (-0.2, 0.0, 0.05), (1.3, 0.8, 0.08), rot=(0, 0, 12))
    m.box("iron", (0.25, 0.1, 0.16), (1.0, 0.6, 0.08), rot=(8, -6, -20))
    m.box("steel_dark", (-0.1, -0.2, 0.27), (0.8, 0.5, 0.07), rot=(-10, 5, 35))
    m.cyl("iron", (0.55, -0.35, 0.12), 0.12, 0.12, 0.5, n=6, rot=(0, 80, 30))


def mech_parts(m):
    m.cyl(("iron", "steel_dark"), (0, 0, 0.02), 0.42, 0.42, 0.16, n=8)
    for i in range(8):
        a = i * math.pi / 4
        m.box("steel_dark", (0.48 * math.cos(a), 0.48 * math.sin(a), 0.1), (0.2, 0.16, 0.16),
              rot=(0, 0, math.degrees(a)))
    m.cyl("shadow", (0, 0, 0.17), 0.14, 0.14, 0.03, n=8)
    m.cyl("steel", (0.55, 0.45, 0.0), 0.26, 0.26, 0.1, n=8)
    for i in range(6):
        a = i * math.pi / 3
        m.box("steel", (0.55 + 0.3 * math.cos(a), 0.45 + 0.3 * math.sin(a), 0.05), (0.12, 0.1, 0.1),
              rot=(0, 0, math.degrees(a)))
    m.cyl("brass", (-0.6, 0.4, 0.06), 0.07, 0.07, 0.7, n=6, rot=(0, 90, 20))


def cloth(m):
    m.box(("plaster", "cord"), (0, 0, 0.14), (1.1, 0.7, 0.26))
    m.box("cord", (0, 0, 0.29), (1.12, 0.72, 0.05))
    m.box("leather", (0.15, 0, 0.17), (0.12, 0.76, 0.3))
    m.box(("plaster", "cord"), (-0.35, 0.1, 0.36), (0.5, 0.45, 0.1), rot=(0, 0, 15))


def leather(m):
    # Two rolled hides, tied with a cord.
    for y, x0 in ((-0.22, -0.7), (0.24, -0.6)):
        m.cyl(("leather", "timber_dark"), (x0, y, 0.2), 0.2, 0.2, 1.3, n=7, rot=(0, 90, 0))
        m.cyl("timber_dark", (x0 + 1.3, y, 0.2), 0.13, 0.13, 0.02, n=7, rot=(0, 90, 0))
    m.cyl("cord", (-0.1, 0.01, 0.2), 0.43, 0.43, 0.1, n=8, rot=(0, 90, 0), scale=(1, 0.5, 1))


def machete(m):
    m.cyl("leather", (-1.05, 0, 0.07), 0.08, 0.08, 0.62, n=6, rot=(0, 90, 0))
    m.cyl("brass", (-1.12, 0, 0.07), 0.1, 0.1, 0.08, n=6, rot=(0, 90, 0))
    m.box("iron", (-0.42, 0, 0.07), (0.08, 0.3, 0.12))
    m.loft("steel", [(0, 0.1, 0.035), (1.45, 0.13, 0.03), (1.8, 0.02, 0.01)], n=4, turn=0,
           at=(-0.38, 0, 0.07), rot=(0, 90, 0))
    m.box("steel_dark", (0.3, 0, 0.075), (1.2, 0.03, 0.05))


def fire_axe(m):
    m.cyl(("timber", "bark"), (-1.2, 0, 0.08), 0.08, 0.07, 2.3, n=6, rot=(0, 90, 0))
    m.box("leather", (-1.05, 0, 0.08), (0.45, 0.19, 0.19))
    m.box("iron", (1.0, 0, 0.09), (0.26, 0.22, 0.2))
    m.loft("steel_dark", [(0, 0.12, 0.1), (0.8, 0.42, 0.04)], n=4, turn=0, at=(1.0, 0.08, 0.09), rot=(-90, 0, 0))
    m.box("steel", (1.0, 0.84, 0.09), (0.86, 0.06, 0.04))
    m.box("steel_dark", (1.0, -0.26, 0.09), (0.18, 0.36, 0.12))


def stash_chest(m):
    w, d, h = 5.0, 3.0, 2.4
    m.box("plank", (0, 0, h / 2), (w, d, h))
    for x in (-w / 2 + 0.2, w / 2 - 0.2):
        for y in (-d / 2 + 0.2, d / 2 - 0.2):
            m.box("timber_dark", (x, y, h / 2), (0.36, 0.36, h))
    for y in (-d / 2, d / 2):
        m.box("iron", (0, y, h - 0.25), (w + 0.06, 0.1, 0.3))
        m.box("iron", (0, y, 0.25), (w + 0.06, 0.1, 0.3))
    m.box("timber_dark", (0, 0, h + 0.15), (w + 0.1, d + 0.1, 0.3))
    m.loft("iron", [(0, 1.0, 1.0), (0.55, 0.8, 0.8)], n=4, turn=0, at=(0, 0, h + 0.3))
    for x in (-1.5, 1.5):
        m.box("brass", (x, 0, h + 0.6), (0.3, d + 0.12, 0.12))
    m.box("brass", (0, -d / 2 - 0.06, h - 0.1), (0.7, 0.12, 0.8))


def craft_bench(m):
    w, d = 6.0, 3.0
    for x in (-2.4, 2.4):
        for y in (-1.1, 1.1):
            m.box("timber_dark", (x, y, 1.5), (0.45, 0.45, 3.0))
    m.box("timber", (0, 0, 1.0), (5.2, 2.4, 0.2))
    m.box("plank", (0, 0, 3.15), (w, d, 0.35))
    m.box("timber_dark", (0, -d / 2, 2.8), (w, 0.15, 0.35))
    # Anvil: base, waist, body and horn.
    m.box("iron", (-1.3, 0, 3.45), (1.4, 0.9, 0.25))
    m.box("iron", (-1.3, 0, 3.75), (0.7, 0.55, 0.4))
    m.box("steel_dark", (-1.3, 0, 4.1), (1.7, 0.7, 0.35))
    m.cyl("steel_dark", (-0.45, 0, 4.1), 0.3, 0.02, 0.8, n=6, rot=(0, 90, 0))
    # Tools on the bench top and a vice at the right end.
    m.cyl("timber", (1.2, -0.6, 3.38), 0.07, 0.07, 1.2, n=6, rot=(0, 90, 25))
    m.box("iron", (1.85, -0.3, 3.45), (0.35, 0.5, 0.25), rot=(0, 0, 25))
    m.box("steel", (0.6, 0.7, 3.36), (1.0, 0.12, 0.06), rot=(0, 0, -10))
    m.box("iron", (2.5, 0.6, 3.55), (0.6, 0.6, 0.45))


def trophy_pedestal(m):
    m.box("stone_dark", (0, 0, 0.2), (2.6, 2.6, 0.4))
    m.box("stone", (0, 0, 0.55), (2.2, 2.2, 0.3))
    m.loft(("stone_light", "stone"), [(0, 0.95, 0.95), (2.4, 0.75, 0.75)], n=8, at=(0, 0, 0.7))
    m.box("stone", (0, 0, 3.2), (2.4, 2.4, 0.25))
    m.box("brass", (0, 0, 3.36), (1.6, 1.6, 0.08))


def resource_generator(m):
    # A small hand-cranked collector: stone base, timber hopper, iron bands and a crank wheel.
    m.box("stone_dark", (0, 0, 0.2), (3.2, 2.6, 0.4))
    m.box("timber_dark", (0, 0, 1.3), (2.2, 1.8, 1.8))
    for z in (0.7, 1.9):
        m.box("iron", (0, 0, z), (2.3, 1.9, 0.18))
    m.loft("plank", [(0, 1.6, 1.35), (1.1, 1.0, 0.85)], n=4, turn=0, at=(0, 0, 3.3), rot=(180, 0, 45))
    m.box("iron", (0, 0, 3.3), (3.3, 2.8, 0.16))
    m.cyl("iron", (1.1, 0, 1.3), 0.12, 0.12, 0.7, n=6, rot=(0, 90, 0))
    m.cyl("steel_dark", (1.75, 0, 1.3), 0.62, 0.62, 0.12, n=8, rot=(0, 90, 0))
    m.cyl("shadow", (1.8, 0, 1.3), 0.4, 0.4, 0.14, n=8, rot=(0, 90, 0))
    m.box("timber", (1.9, 0.0, 1.75), (0.12, 0.12, 0.5))
    m.box("plank", (-0.6, -1.0, 0.75), (0.9, 0.5, 0.7))


ASSETS = [
    ("mdl_mat_stone", "Stone", "material", stone),
    ("mdl_mat_lumber", "Lumber", "material", lumber),
    ("mdl_mat_scrap_metal", "Scrap Metal", "material", scrap_metal),
    ("mdl_mat_mech_parts", "Mechanical Parts", "material", mech_parts),
    ("mdl_mat_cloth", "Cloth", "material", cloth),
    ("mdl_mat_leather", "Leather", "material", leather),
    ("mdl_wpn_machete", "Machete", "weapon", machete),
    ("mdl_wpn_fire_axe", "Fire axe", "weapon", fire_axe),
    ("mdl_prop_stash_chest", "Stash chest", "prop", stash_chest),
    ("mdl_prop_craft_bench", "Craft bench", "prop", craft_bench),
    ("mdl_prop_trophy_pedestal", "Trophy pedestal", "prop", trophy_pedestal),
    ("mdl_prop_resource_generator", "Resource generator", "prop", resource_generator),
]


def build(key, fn, mat):
    m = Mesh(sum(map(ord, key)))
    fn(m)
    return [m.obj(key, mat)]

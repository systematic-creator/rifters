"""Renders one preview tile per asset."""
import math, os
import bpy
from mathutils import Vector


def setup(size=420):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 2
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.8, 0.85, 0.95, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.world = w
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.6
    sun.data.angle = 0.2
    sun.rotation_euler = (math.radians(50), 0, math.radians(-30))
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    sc.collection.objects.link(cam)
    sc.camera = cam


def tile(objs, path, yaw=30, pitch=20):
    sc = bpy.context.scene
    bpy.context.view_layer.update()
    keep = set(objs)
    for o in sc.objects:
        if o.type == "MESH":
            o.hide_render = o not in keep
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in objs:
        e = o.evaluated_get(dg)
        pts += [e.matrix_world @ v.co for v in e.data.vertices]
    d = Vector((math.sin(math.radians(yaw)) * math.cos(math.radians(pitch)),
                -math.cos(math.radians(yaw)) * math.cos(math.radians(pitch)), math.sin(math.radians(pitch))))
    q = (-d).to_track_quat("-Z", "Y")
    inv = q.inverted()
    loc = [inv @ p for p in pts]
    lo = Vector([min(p[i] for p in loc) for i in range(3)])
    hi = Vector([max(p[i] for p in loc) for i in range(3)])
    c = q @ ((lo + hi) / 2)
    span = max(hi.x - lo.x, hi.y - lo.y)
    cam = sc.camera
    cam.rotation_euler = q.to_euler()
    cam.location = c + d * (span * 3 + 10)
    cam.data.ortho_scale = span * 1.12
    cam.data.clip_end = span * 10 + 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)

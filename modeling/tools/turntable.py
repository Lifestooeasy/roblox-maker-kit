"""Blender (headless): four pictures of a GLB (front, left, back, three-quarter), backface culling ON,
so a face wound the wrong way shows as a hole, as it does in Roblox.

    blender -b -P turntable.py -- in.glb out/name [--res 512]

Writes out/name.front.png, .left.png, .back.png, .3q.png.
"""
import math
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, DST = argv[0], argv[1]
RES = int(argv[argv.index("--res") + 1]) if "--res" in argv else 512

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in objs:
    for m in o.data.materials:
        if m:
            m.use_backface_culling = True

mins = Vector((1e9, 1e9, 1e9))
maxs = Vector((-1e9, -1e9, -1e9))
for o in objs:
    for c in o.bound_box:
        w = o.matrix_world @ Vector(c)
        mins = Vector(map(min, mins, w))
        maxs = Vector(map(max, maxs, w))
center = (mins + maxs) / 2
radius = (maxs - mins).length / 2

scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.display.shading.show_backface_culling = True
scene.display.shading.show_cavity = True
scene.render.resolution_x = RES
scene.render.resolution_y = RES
scene.render.film_transparent = False
scene.world = bpy.data.worlds.new("w")
scene.world.color = (0.16, 0.18, 0.24)

cam_data = bpy.data.cameras.new("cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = radius * 2.2
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam

VIEWS = [("front", 0), ("left", 90), ("back", 180), ("3q", 35)]
paths = []
for name, azim in VIEWS:
    a = math.radians(azim)
    elev = math.radians(12 if name == "3q" else 5)
    d = radius * 4
    # azimuth 0 looks from Blender -Y (glTF +Z front) toward the object
    pos = center + Vector((d * math.sin(a) * math.cos(elev), -d * math.cos(a) * math.cos(elev), d * math.sin(elev)))
    cam.location = pos
    cam.rotation_euler = (center - pos).to_track_quat("-Z", "Y").to_euler()
    p = f"{DST}.{name}.png"
    scene.render.filepath = p
    bpy.ops.render.render(write_still=True)
    paths.append(p)
print("TURNTABLE", ";".join(paths))

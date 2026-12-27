"""Blender (headless, 4.2 or newer): dense mesh -> low-poly PLY.

    blender -b -P decimate.py -- in.glb out.ply TARGET_TRIS [PLANAR_DEG] [VOXEL_FRAC]

VOXEL_FRAC above 0 (try 0.0025) first rebuilds the mesh as one watertight shell, voxel size = that share of
the bbox diagonal. Without it, generated meshes made of many open shells often stall far above the target.
Collapse only merges edges, never deletes a whole part: thin parts get thinner, they do not vanish.
PLANAR_DEG above 0 also flattens faces that lie almost in one plane.
"""
import math
import sys

import bpy

a = sys.argv[sys.argv.index("--") + 1:]
src, dst, target = a[0], a[1], int(a[2])
planar = float(a[3]) if len(a) > 3 else 0.0
voxel = float(a[4]) if len(a) > 4 else 0.0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
if len(objs) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=1e-5)          # weld UV-seam splits so collapse sees one surface
bpy.ops.mesh.quads_convert_to_tris()
bpy.ops.object.mode_set(mode="OBJECT")

if voxel > 0:
    diag = max(obj.dimensions.length, 1e-6)
    obj.data.remesh_voxel_size = voxel * diag
    obj.data.use_remesh_fix_poles = True
    bpy.ops.object.voxel_remesh()
    print(f"[decimate] voxel remesh {voxel * diag:.4f} -> {len(obj.data.polygons)} faces")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode="OBJECT")
n0 = len(obj.data.polygons)
# planar dissolve removes faces, so collapse to a bit above target first when it is on
collapse_to = int(target * (1.35 if planar > 0 else 1.0))
# one pass stalls above target on open/non-manifold raw meshes (982k -> 5.4k asked 3k) -> repeat until there
for _ in range(8):
    n = len(obj.data.polygons)
    if n <= collapse_to * 1.02:
        break
    m = obj.modifiers.new("Collapse", "DECIMATE")
    m.decimate_type = "COLLAPSE"
    m.ratio = collapse_to / n
    m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=m.name)
    print(f"[decimate] pass: {n} -> {len(obj.data.polygons)}")
if planar > 0:
    p = obj.modifiers.new("Planar", "DECIMATE")
    p.decimate_type = "DISSOLVE"
    p.angle_limit = math.radians(planar)
    bpy.ops.object.modifier_apply(modifier=p.name)
    t = obj.modifiers.new("Tri", "TRIANGULATE")
    bpy.ops.object.modifier_apply(modifier=t.name)
print(f"[decimate] {n0} -> {len(obj.data.polygons)} tris")
bpy.ops.wm.ply_export(filepath=dst, export_selected_objects=False, export_uv=False, export_normals=False,
                      export_colors="NONE", apply_modifiers=True, forward_axis="NEGATIVE_Z", up_axis="Y")   # back to the glTF/raw frame

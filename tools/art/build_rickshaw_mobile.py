"""Blender offline conversion of licensed Mint Indian Auto Rickshaw GLB.
Usage: blender -b --factory-startup --python tools/art/build_rickshaw_mobile.py -- input.glb output.glb
"""
from __future__ import annotations
import sys
import bpy
from mathutils import Vector
from pathlib import Path

source, dest = map(Path, sys.argv[sys.argv.index("--")+1:])
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
assert len(meshes) == 1, "Asset source changed: expected single mesh"
obj = meshes[0]
assert obj.data.uv_layers, "Authored UVs are required"
assert len(obj.data.materials) == 1, "Expected one mobile material"
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
obj.data.calc_loop_triangles()
before = len(obj.data.loop_triangles)
modifier = obj.modifiers.new("OfflineMobileDecimation", "DECIMATE")
modifier.decimate_type = "COLLAPSE"
modifier.ratio = min(1.0, 3600.0 / before)
modifier.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=modifier.name)
obj.data.calc_loop_triangles()
after = len(obj.data.loop_triangles)
assert 1200 <= after <= 4000, after
points = [v.co for v in obj.data.vertices]
lo = Vector(tuple(min(p[i] for p in points) for i in range(3)))
hi = Vector(tuple(max(p[i] for p in points) for i in range(3)))
offset = Vector(((lo.x+hi.x)*0.5,(lo.y+hi.y)*0.5,lo.z))
for v in obj.data.vertices:
    v.co -= offset
obj.data.update()
obj.name = "IndianAutoRickshaw"
obj.data.name = "IndianAutoRickshawMesh"
for image in bpy.data.images:
    w, h = image.size
    if max(w,h)>512:
        scale = 512/max(w,h)
        image.scale(round(w*scale), round(h*scale))
        image.pack()
assert obj.data.uv_layers
assert all(c is not None for c in obj.data.materials)
bpy.ops.export_scene.gltf(filepath=str(dest.resolve()),export_format="GLB",export_apply=True,export_texcoords=True,export_normals=True,export_tangents=True)
print(f"RICKSHAW_MOBILE_SOURCE triangles={before} reduced={after} dims={hi-lo}")

import bpy
import os
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
src = os.path.abspath("cars/2027_nissan_z_performance.glb")
dst_dir = os.path.abspath("cars_optimized")
os.makedirs(dst_dir, exist_ok=True)
dst = os.path.join(dst_dir, "2027_nissan_z_performance.glb")

bpy.ops.import_scene.gltf(filepath=src)

def world_bbox(obj):
    pts = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    xs = [p.x for p in pts]
    ys = [p.y for p in pts]
    zs = [p.z for p in pts]
    return min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)

body_min_z = 1e9
wheel_objs = []
for obj in bpy.context.scene.objects:
    if obj.type == 'MESH':
        mnx, mxx, mny, mxy, mnz, mxz = world_bbox(obj)
        lname = obj.name.lower()
        if any(k in lname for k in ("wheel", "tire", "rim", "tyre")):
            wheel_objs.append((obj, mnz, mxz))
        else:
            body_min_z = min(body_min_z, mnz)

print(f"Body min Z: {body_min_z:.4f}, Wheel mesh count: {len(wheel_objs)}")
if wheel_objs:
    w_min_z = min(w[1] for w in wheel_objs)
    print(f"Wheels current min Z: {w_min_z:.4f}")
    # Ensure wheels sit at z = 0.0 (ground) and below body_min_z if they were raised
    if w_min_z > 0.01 or w_min_z > body_min_z:
        dz = -w_min_z
        print(f"Shifting wheel meshes by dZ = {dz:.4f}")
        for obj, _, _ in wheel_objs:
            obj.location.z += dz
    else:
        print("Wheels already at or below ground level; no Z shift needed.")

bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB')
print(f"Exported: {dst}")

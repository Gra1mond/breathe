from pathlib import Path
import bpy
import numpy as np
from math import pi

target = Path(__file__).resolve().parents[2] / "game/models"
scene = bpy.context.scene
scene.frame_set(1)
body = scene.objects["Industrial blower"]
front = scene.objects["Main impeller"]
rear = scene.objects["Cooling impeller"]
body.name = "BlowerHousing"
front.name = "Rotor"
rear.name = "CoolingRotor"

# Remove the fused Tripo grille inside the rim. Keep the replacement on both LODs.
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
bpy.context.view_layer.objects.active = body
mesh = body.data
coords = np.empty(len(mesh.vertices)*3, dtype=np.float32)
mesh.vertices.foreach_get("co", coords)
x, y, z = coords.reshape(-1, 3).T
cut = (x > .401) & (np.hypot(y-.015, z-.47) < .143)
mesh.vertices.foreach_set("select", cut)
mesh.edges.foreach_set("select", np.zeros(len(mesh.edges), dtype=bool))
mesh.polygons.foreach_set("select", np.zeros(len(mesh.polygons), dtype=bool))
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.delete(type="VERT")
bpy.ops.object.mode_set(mode="OBJECT")

def shade(mat, color):
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = .58

shade(bpy.data.materials["Dark shroud"], (.004, .008, .012))
shade(bpy.data.materials["Satin alloy"], (.14, .22, .26))
guard = bpy.data.materials.new("Cooling guard")
shade(guard, (.018, .046, .063))
parts = []
for radius, thickness in [(.144,.009), (.102,.0035)]:
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=thickness,
        major_segments=64, minor_segments=8, location=(.417,.015,.47), rotation=(0,pi/2,0))
    parts.append(bpy.context.object)
for i in range(8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=.003, depth=.288,
        location=(.417,.015,.47), rotation=(i*pi/8,0,0))
    parts.append(bpy.context.object)
bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=.055, depth=.015,
    location=(.418,.015,.47), rotation=(0,pi/2,0))
parts.append(bpy.context.object)
for part in parts:
    part.select_set(True)
bpy.ops.object.join()
bpy.context.object.name = "CoolingGuard"
bpy.context.object.data.materials.append(guard)
bpy.ops.object.select_all(action="DESELECT")
for part in (body, front):
    part.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(target / "blower_close.glb"), use_selection=True,
                          export_animations=False, export_apply=True)
for part, count in [(body, 17000), (front, 2000)]:
    reduce = part.modifiers.new("Distance mesh", "DECIMATE")
    reduce.ratio = count / len(part.data.polygons)
for obj in scene.objects:
    if obj.type != "CAMERA":
        obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(target / "blower.glb"), use_selection=True,
                          export_animations=False, export_apply=True)

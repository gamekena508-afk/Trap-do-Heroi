"""Render de prova de um GLB: fundo neutro, luz de estúdio, três ângulos."""
import argparse, math, os, sys
import bpy
from mathutils import Vector

def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--entrada", required=True)
    p.add_argument("--saida", required=True)
    p.add_argument("--largura", type=int, default=900)
    return p.parse_args(argv)

a = args()
bpy.ops.wm.read_homefile(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a.entrada)
malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
cantos = [o.matrix_world @ Vector(c) for o in malhas for c in o.bound_box]
minv = Vector((min(c.x for c in cantos), min(c.y for c in cantos), min(c.z for c in cantos)))
maxv = Vector((max(c.x for c in cantos), max(c.y for c in cantos), max(c.z for c in cantos)))
centro = (minv + maxv) / 2.0
tam = max((maxv - minv).length, 0.5)

mundo = bpy.data.worlds.new("W")
bpy.context.scene.world = mundo
mundo.use_nodes = True
mundo.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.47, 0.52, 1)
mundo.node_tree.nodes["Background"].inputs[1].default_value = 1.1

sol = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", type="SUN"))
sol.data.energy = 4.0
sol.rotation_euler = (math.radians(52), 0, math.radians(35))
bpy.context.collection.objects.link(sol)

cam_data = bpy.data.cameras.new("Cam")
cam = bpy.data.objects.new("Cam", cam_data)
bpy.context.collection.objects.link(cam)
bpy.context.scene.camera = cam
d = tam * 1.5
cam.location = centro + Vector((d * 0.75, -d * 0.9, d * 0.45))
direcao = centro - cam.location
cam.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()

cena = bpy.context.scene
# Nem toda build tem o mesmo nome de engine; tenta na ordem e cai pro Workbench.
for motor in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "BLENDER_WORKBENCH"):
    try:
        cena.render.engine = motor
        break
    except (TypeError, ValueError):
        continue
cena.render.resolution_x = a.largura
cena.render.resolution_y = int(a.largura * 0.75)
cena.render.filepath = a.saida
os.makedirs(os.path.dirname(a.saida) or ".", exist_ok=True)
bpy.ops.render.render(write_still=True)
print("RENDER_OK", a.saida, "tam=%.2f" % tam)

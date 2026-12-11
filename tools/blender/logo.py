import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from common import *
out = sys.argv[-1]
sc = reset()
sc.render.resolution_x = 1600; sc.render.resolution_y = 900
# Fuente Inter ExtraBold (licencia OFL). Si no está instalada se usa la fuente de Blender.
FONT = "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf"
font = bpy.data.fonts.load(FONT) if os.path.exists(FONT) else bpy.data.fonts.load("<builtin>")
gold = mat("gold", (1.0, 0.72, 0.22), metallic=1.0, rough=0.16)
edge = mat("edge", (0.008, 0.06, 0.02), rough=0.3, coat=0.8)
red = mat("red", (0.6, 0.02, 0.03), rough=0.2, coat=1.0)
cream = mat("cream", (1.0, 0.95, 0.8), metallic=0.0, rough=0.25, emit=(1.0, 0.9, 0.6), emit_strength=0.3)
letters = {}
for body, z, size in (("DINO", 0.62, 1.45), ("RUNNER", -0.25, 1.02)):
    letters[body] = text(body, font, size=size, extrude=0.16, bevel=0.035, loc=(0, 0, z), material=gold)
    text(body, font, size=size, extrude=0.12, bevel=0.0, offset=0.08, loc=(0, 0.2, z), material=edge)
plate_root = bpy.data.objects.new("plate", None); bpy.context.collection.objects.link(plate_root)
plate_root.location = (2.5, -0.3, 0.12); plate_root.rotation_euler = (0, math.radians(-9), 0)
cube("badge_edge", (0, 0.2, 0), (1.12, 0.2, 0.86), edge, plate_root, bevel=0.14)
cube("badge", (0, 0.05, 0), (1.0, 0.2, 0.74), red, plate_root, bevel=0.12)
t = text("3D", font, size=0.7, extrude=0.08, bevel=0.025, loc=(0, -0.08, -0.255), material=cream)
t.parent = plate_root
from mathutils import Vector as V
def bbox(ob):
    dg = bpy.context.evaluated_depsgraph_get(); e = ob.evaluated_get(dg)
    pts = [e.matrix_world @ V(c) for c in e.bound_box]
    return min(p.x for p in pts), max(p.x for p in pts), min(p.z for p in pts), max(p.z for p in pts)
bpy.context.view_layer.update()
dx0, dx1, dz0, dz1 = bbox(letters["DINO"])
print("DINO bbox", dx0, dx1, dz0, dz1)
dino = voxel_dino(origin=(dx1 - 0.6, 0.05, dz1 - 0.02), s=0.33)
dino.rotation_euler = (0, 0, math.radians(-35))
softbox((0.3, -16, 2.5), (0.3, 0, 0.4), (22, 9), 2.2)
area("key", (-4, -6, 5), (0, 0, 0.4), 1800, 4, (1.0, 0.92, 0.78))
area("strip", (3, -5, 3), (0, 0, 0.4), 900, 1.2, (1.0, 1.0, 1.0))
area("fill", (6, -4, -1), (0, 0, 0.4), 400, 4, (0.7, 0.85, 1.0))
area("rim", (-2, 5, 4), (0, 0, 0.4), 1200, 6, (0.5, 1.0, 0.6))
camera((0.3, -13, 1.0), (0.3, 0, 0.75), lens=55)
sc.render.filepath = out
bpy.ops.render.render(write_still=True)

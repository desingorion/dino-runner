import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from common import *
out = sys.argv[-1]
sc = reset()
sc.render.resolution_x = 512; sc.render.resolution_y = 512
dino = voxel_dino(origin=(0, 0, 0), s=1.0)
dino.rotation_euler = (0, 0, math.radians(-35))
area("key", (-4, -6, 6), (0, 0, 1.4), 2200, 4, (1.0, 0.92, 0.8))
area("rim", (3, 5, 4), (0, 0, 1.4), 2500, 3, (1.0, 0.8, 0.3))
area("fill", (6, -3, 1), (0, 0, 1.4), 500, 4, (0.7, 0.85, 1.0))
camera((1.2, -9.5, 2.6), (0.15, 0, 1.35), lens=50)
sc.render.filepath = out
bpy.ops.render.render(write_still=True)

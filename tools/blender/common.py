import bpy, math
from mathutils import Vector

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 160
    sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    sc.view_settings.exposure = -0.2
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new("W"); sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes['Background']
    sky = nt.nodes.new('ShaderNodeTexGradient')
    coord = nt.nodes.new('ShaderNodeTexCoord')
    mapn = nt.nodes.new('ShaderNodeMapping')
    mapn.inputs['Rotation'].default_value = (0, math.radians(-90), 0)
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = (0.01, 0.01, 0.012, 1)
    ramp.color_ramp.elements[1].color = (1.0, 0.8, 0.5, 1)
    ramp.color_ramp.elements[0].position = 0.45
    nt.links.new(coord.outputs['Generated'], mapn.inputs['Vector'])
    nt.links.new(coord.outputs['Normal'], sky.inputs['Vector'])
    nt.links.new(sky.outputs['Fac'], ramp.inputs['Fac'])
    nt.links.new(ramp.outputs['Color'], bg.inputs['Color'])
    bg.inputs['Strength'].default_value = 0.9
    return sc

def mat(name, color, metallic=0.0, rough=0.4, emit=None, emit_strength=0.0, coat=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    p = m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value = (*color, 1)
    p.inputs['Metallic'].default_value = metallic
    p.inputs['Roughness'].default_value = rough
    if coat:
        p.inputs['Coat Weight'].default_value = coat
    if emit:
        p.inputs['Emission Color'].default_value = (*emit, 1)
        p.inputs['Emission Strength'].default_value = emit_strength
    return m

def text(body, font, size=1.0, extrude=0.18, bevel=0.03, offset=0.0, loc=(0,0,0), align='CENTER', material=None):
    cu = bpy.data.curves.new(body, 'FONT')
    cu.body = body
    cu.font = font
    cu.size = size
    cu.extrude = extrude
    cu.bevel_depth = bevel
    cu.bevel_resolution = 4
    cu.offset = offset
    cu.align_x = align
    cu.align_y = 'BOTTOM_BASELINE'
    cu.space_character = 1.04
    ob = bpy.data.objects.new(body, cu)
    bpy.context.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = (math.radians(90), 0, 0)
    if material: cu.materials.append(material)
    return ob

def cube(name, loc, scale, material, parent=None, bevel=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    ob = bpy.context.active_object; ob.name = name
    ob.scale = scale
    ob.data.materials.append(material)
    if bevel:
        md = ob.modifiers.new("b", 'BEVEL'); md.width = bevel; md.segments = 3
        md.limit_method = 'NONE'
    if parent: ob.parent = parent
    return ob

def area(name, loc, target, energy, size, color=(1,1,1)):
    ld = bpy.data.lights.new(name, 'AREA'); ld.energy = energy; ld.size = size; ld.color = color
    ob = bpy.data.objects.new(name, ld); bpy.context.collection.objects.link(ob)
    ob.location = loc
    d = Vector(target) - Vector(loc)
    ob.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    return ob

def camera(loc, target, lens=50, ortho=None):
    cd = bpy.data.cameras.new("Cam"); cd.lens = lens
    if ortho: cd.type = 'ORTHO'; cd.ortho_scale = ortho
    ob = bpy.data.objects.new("Cam", cd); bpy.context.collection.objects.link(ob)
    ob.location = loc
    d = Vector(target) - Vector(loc)
    ob.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.camera = ob
    return ob

GREEN = (0.004, 0.1, 0.03)
GREEN_DARK = (0.0015, 0.035, 0.012)

def voxel_dino(origin=(0,0,0), s=1.0, gold=False):
    """Dino de bloques como el del juego (mira a +X)."""
    root = bpy.data.objects.new("Dino", None); bpy.context.collection.objects.link(root)
    root.location = origin; root.scale = (s, s, s)
    body_c = (1.0, 0.62, 0.05) if gold else GREEN
    dark_c = (0.55, 0.28, 0.0) if gold else GREEN_DARK
    body = mat("dino_body", body_c, metallic=0.6 if gold else 0.0, rough=0.35, coat=0.5)
    dark = mat("dino_dark", dark_c, rough=0.5)
    white = mat("eye_w", (0.95, 0.95, 0.95), rough=0.3)
    black = mat("eye_b", (0.01, 0.01, 0.01), rough=0.2, coat=1.0)
    cube("torso", (0, 0, 1.15), (1.5, 0.9, 0.95), body, root)
    cube("neck", (0.75, 0, 1.75), (0.55, 0.6, 0.8), body, root)
    cube("head", (1.15, 0, 2.3), (1.15, 0.75, 0.62), body, root)
    cube("jaw", (1.25, 0, 1.92), (0.95, 0.6, 0.22), dark, root)
    cube("eye", (1.4, -0.38, 2.42), (0.22, 0.04, 0.2), white, root, bevel=0.01)
    cube("pupil", (1.46, -0.41, 2.44), (0.11, 0.03, 0.12), black, root, bevel=0.005)
    cube("eye2", (1.4, 0.38, 2.42), (0.22, 0.04, 0.2), white, root, bevel=0.01)
    cube("tail1", (-1.2, 0, 1.25), (1.0, 0.6, 0.55), body, root)
    cube("tail2", (-2.0, 0, 1.38), (0.8, 0.4, 0.32), body, root)
    for i, x in enumerate((-0.45, 0.05)):
        cube("plate%d" % i, (x, 0, 1.75), (0.3, 0.25, 0.3), dark, root)
    cube("legL", (0.25, -0.3, 0.42), (0.35, 0.3, 0.75), dark, root)
    cube("legR", (-0.35, 0.3, 0.42), (0.35, 0.3, 0.75), dark, root)
    cube("footL", (0.38, -0.3, 0.06), (0.55, 0.32, 0.14), dark, root)
    cube("footR", (-0.22, 0.3, 0.06), (0.55, 0.32, 0.14), dark, root)
    cube("arm", (0.85, -0.45, 1.25), (0.35, 0.2, 0.18), dark, root)
    return root

def softbox(loc, target, size, strength, top=(1.0, 0.85, 0.6), bottom=(0.05, 0.03, 0.02)):
    """Plano emisivo invisible a cámara que da reflejos degradados al metal."""
    bpy.ops.mesh.primitive_plane_add(size=1, location=loc)
    ob = bpy.context.active_object; ob.scale = (size[0], size[1], 1)
    d = Vector(target) - Vector(loc)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    m = bpy.data.materials.new("softbox"); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    o = nt.nodes.new('ShaderNodeOutputMaterial'); e = nt.nodes.new('ShaderNodeEmission')
    tc = nt.nodes.new('ShaderNodeTexCoord'); sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    r = nt.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].color = (*bottom, 1); r.color_ramp.elements[1].color = (*top, 1)
    r.color_ramp.elements[0].position = 0.35; r.color_ramp.elements[1].position = 0.75
    nt.links.new(tc.outputs['UV'], sep.inputs[0]); nt.links.new(sep.outputs['Y'], r.inputs['Fac'])
    nt.links.new(r.outputs['Color'], e.inputs['Color']); e.inputs['Strength'].default_value = strength
    nt.links.new(e.outputs[0], o.inputs['Surface'])
    ob.data.materials.append(m)
    ob.visible_camera = False
    return ob

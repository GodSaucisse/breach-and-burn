"""Generates the sector 1 "ruined city" asset kit, the militia soldier and the weapon models.

Run (headless):  blender --background --factory-startup --python tools/blender/city_kit.py
Outputs .glb files into assets/models/generated/. Re-run to regenerate everything.

Conventions: 1 unit = 1 m, Blender Z up. Models face +Y in Blender (= -Z "forward" in Godot).
Origins are at the bottom center (props) or at the grip (weapons).
Materials are flat colors; Godot replaces them with the shared stylized shader by color.
"""
import math
import os
import random

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "generated")
random.seed(1234)

_materials = {}


# --- Helpers ------------------------------------------------------------------------------

def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.objects):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def mat(name, rgb, rough=0.85, metal=0.0):
    key = name
    if key in _materials:
        return _materials[key]
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    m.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    _materials[key] = m
    return m


def _finish(obj, material, bevel):
    obj.data.materials.append(material)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    return obj


def box(name, size, loc, material, bevel=0.02, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(o, material, bevel)


def cyl(name, radius, depth, loc, material, rot=(0.0, 0.0, 0.0), verts=16, bevel=0.01, radius_top=None):
    if radius_top is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=radius_top, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    return _finish(o, material, bevel)


def sphere(name, radius, loc, material, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=radius, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.ops.object.shade_smooth()
    return _finish(o, material, 0.0)


def bake_vertex_colors(obj):
    """Writes each face's material color into a vertex color attribute, so the whole
    model can use a single material (1 draw call instead of one per material)."""
    mesh = obj.data
    attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for poly in mesh.polygons:
        m = obj.material_slots[poly.material_index].material if obj.material_slots else None
        c = m.diffuse_color if m is not None else (1, 1, 1, 1)
        for li in poly.loop_indices:
            attr.data[li].color = (c[0], c[1], c[2], 1.0)
    mesh.color_attributes.active_color = attr


def join_all(name, single_material=True):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = objs[0]
    obj.name = name
    if single_material:
        bake_vertex_colors(obj)
        obj.data.materials.clear()
        obj.data.materials.append(mat("vc", (1.0, 1.0, 1.0)))
    return obj


def export(rel_path):
    path = os.path.join(OUT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    kwargs = dict(filepath=path, export_format="GLB", use_selection=False, export_apply=True, export_yup=True)
    try:
        bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kwargs)
    except TypeError:
        bpy.ops.export_scene.gltf(**kwargs)
    print("exported", rel_path)


# --- Palette (sector 1: ochre, dust, sunset) --------------------------------------------------

PLASTERS = [(0.74, 0.55, 0.36), (0.66, 0.40, 0.28), (0.78, 0.68, 0.52), (0.60, 0.48, 0.38)]
STONE = (0.52, 0.46, 0.40)
DARK = (0.10, 0.09, 0.09)
GLASS = (0.16, 0.22, 0.28)
WOOD = (0.55, 0.36, 0.20)
WOOD_DARK = (0.38, 0.24, 0.13)
SAND = (0.50, 0.44, 0.30)
CONCRETE = (0.62, 0.60, 0.56)
RUST = (0.48, 0.24, 0.12)
BURNT = (0.16, 0.13, 0.12)
SHUTTERS = [(0.25, 0.45, 0.42), (0.25, 0.35, 0.55), (0.55, 0.25, 0.20)]
ACCENT = (0.85, 0.20, 0.10)


# --- Building facades (4 m wide, 8 m high, front facing -Y) --------------------------------------

def window(x, z, w, h, shutter_rgb, broken=False, prefix="w"):
    glass = mat("glass_broken" if broken else "glass", DARK if broken else GLASS, rough=0.3 if not broken else 0.9)
    box(prefix + "_glass", (w, 0.08, h), (x, -0.02, z), glass, 0.0)
    frame = mat("frame", (0.85, 0.82, 0.75))
    t = 0.09
    box(prefix + "_ft", (w + 2 * t, 0.16, t), (x, -0.06, z + h / 2 + t / 2), frame, 0.01)
    box(prefix + "_fb", (w + 2 * t + 0.1, 0.22, t * 1.4), (x, -0.09, z - h / 2 - t / 2), frame, 0.01)
    box(prefix + "_fl", (t, 0.16, h), (x - w / 2 - t / 2, -0.06, z), frame, 0.01)
    box(prefix + "_fr", (t, 0.16, h), (x + w / 2 + t / 2, -0.06, z), frame, 0.01)
    if shutter_rgb is not None and not broken:
        sh = mat("shutter_%d" % SHUTTERS.index(shutter_rgb), shutter_rgb)
        box(prefix + "_sl", (w * 0.48, 0.05, h), (x - w * 0.78, -0.06, z), sh, 0.01)
        if random.random() < 0.6:
            box(prefix + "_sr", (w * 0.48, 0.05, h), (x + w * 0.78, -0.06, z), sh, 0.01, rot=(0, 0, math.radians(random.uniform(-25, 0))))


def facade(variant, color_idx):
    reset()
    plaster = mat("plaster_%d" % color_idx, PLASTERS[color_idx])
    stone = mat("stone", STONE)
    if variant == "ruined":
        box("wall_l", (2.2, 0.5, 8.0), (-0.9, 0.25, 4.0), plaster, 0.0)
        box("wall_r", (1.8, 0.5, 5.6), (1.1, 0.25, 2.8), plaster, 0.0)
        # Jagged broken edge
        for i in range(6):
            h = random.uniform(0.3, 1.2)
            box("chunk%d" % i, (random.uniform(0.3, 0.6), 0.5, h), (0.3 + i * 0.3, 0.25, 5.6 + h / 2 - 0.2), plaster, 0.04,
                rot=(0, random.uniform(-0.3, 0.3), random.uniform(-0.2, 0.2)))
        # Scorch marks
        burnt = mat("scorch", BURNT)
        box("scorch", (1.4, 0.02, 1.8), (1.0, -0.01, 4.6), burnt, 0.0)
        window(-1.0, 4.6, 0.9, 1.3, None, broken=True, prefix="w1")
        window(-1.0, 6.9, 0.9, 1.0, None, broken=True, prefix="w2")
        window(1.1, 4.0, 0.9, 1.2, None, broken=True, prefix="w3")
    else:
        box("wall", (4.0, 0.5, 8.0), (0, 0.25, 4.0), plaster, 0.0)
        for i, xx in enumerate((-1.0, 1.0)):
            sh = random.choice(SHUTTERS)
            window(xx, 4.6, 0.9, 1.3, sh, broken=random.random() < 0.25, prefix="w%da" % i)
            window(xx, 6.9, 0.9, 1.1, sh, broken=random.random() < 0.3, prefix="w%db" % i)
    # Ground floor
    box("base", (4.02, 0.58, 1.0), (0, 0.21, 0.5), stone, 0.02)
    if variant == "shop":
        box("shop_glass", (3.0, 0.08, 1.7), (0, -0.03, 1.9), mat("glass", GLASS, 0.3), 0.0)
        box("shop_frame", (3.2, 0.2, 0.15), (0, -0.08, 2.82), mat("frame", (0.85, 0.82, 0.75)), 0.01)
        stripe_a = mat("awning_a", ACCENT)
        stripe_b = mat("awning_b", (0.92, 0.88, 0.80))
        for i in range(8):
            box("awn%d" % i, (0.4, 1.1, 0.06), (-1.4 + i * 0.4, -0.5, 3.15), stripe_a if i % 2 == 0 else stripe_b, 0.0,
                rot=(math.radians(-18), 0, 0))
        box("sign", (2.0, 0.1, 0.5), (0, -0.1, 3.7), mat("sign", (0.2, 0.25, 0.3)), 0.02)
    elif variant != "ruined":
        box("door", (1.0, 0.1, 2.1), (0, -0.02, 2.05), mat("door", WOOD_DARK), 0.02)
    # Ledges between floors
    for zz in (3.3, 6.1):
        box("ledge%.1f" % zz, (4.04, 0.66, 0.14), (0, 0.17, zz), stone, 0.02)
    join_all("facade_" + variant)
    export("city/facade_%s.glb" % variant)


# --- Props ------------------------------------------------------------------------------------

def sandbags():
    reset()
    m = mat("sand", SAND)
    m2 = mat("sand_dark", (0.42, 0.37, 0.25))
    for layer in range(3):
        off = 0.25 if layer % 2 else 0.0
        n = 4 if layer % 2 == 0 else 3
        for i in range(n):
            x = -0.75 + off + i * 0.5
            for row in (-0.2, 0.2):
                box("bag", (0.48, 0.34, 0.34), (x, row, 0.17 + layer * 0.31), m if (i + layer) % 2 else m2, 0.12)
    join_all("sandbags")
    export("city/sandbags.glb")


def barrier():
    reset()
    c = mat("concrete", CONCRETE)
    box("base", (3.0, 0.8, 0.3), (0, 0, 0.15), c, 0.03)
    box("mid", (3.0, 0.5, 0.45), (0, 0, 0.52), c, 0.03)
    box("top", (3.0, 0.3, 0.35), (0, 0, 0.92), c, 0.03)
    stripe = mat("stripe", (0.95, 0.55, 0.10))
    for i in range(3):
        box("s%d" % i, (0.35, 0.52, 0.12), (-1.0 + i * 1.0, 0, 0.6), stripe, 0.0)
    join_all("barrier")
    export("city/barrier.glb")


def crates():
    reset()
    w = mat("wood", WOOD)
    wd = mat("wood_dark", WOOD_DARK)
    positions = [(-0.5, -0.5, 0.5), (0.5, -0.5, 0.5), (-0.5, 0.5, 0.5), (0.5, 0.5, 0.5), (-0.4, -0.3, 1.5), (0.45, 0.35, 1.5)]
    for i, (x, y, z) in enumerate(positions):
        rot = random.uniform(-0.15, 0.15) if z > 1 else 0.0
        box("crate%d" % i, (0.96, 0.96, 0.96), (x, y, z), w, 0.03, rot=(0, 0, rot))
        for s in (-1, 1):
            box("plank%d%d" % (i, s), (1.0, 0.98, 0.12), (x, y, z + s * 0.35), wd, 0.01, rot=(0, 0, rot))
    join_all("crates")
    export("city/crates.glb")


def car_wreck():
    reset()
    body = mat("car_body", (0.30, 0.38, 0.45))
    rust = mat("rust", RUST)
    burnt = mat("burnt", BURNT)
    glass = mat("glass", GLASS, 0.3)
    box("chassis", (1.8, 4.0, 0.6), (0, 0, 0.6), body, 0.08)
    box("cabin", (1.6, 2.0, 0.6), (0, -0.2, 1.2), body, 0.1)
    box("windshield", (1.5, 0.08, 0.5), (0, 0.82, 1.2), glass, 0.0, rot=(math.radians(-30), 0, 0))
    box("rust1", (1.82, 1.4, 0.3), (0, 1.2, 0.6), rust, 0.03)
    box("scorch", (1.0, 1.2, 0.02), (0.1, -0.6, 1.51), burnt, 0.0)
    for x in (-0.85, 0.85):
        for y in (-1.3, 1.3):
            cyl("wheel", 0.36, 0.3, (x, y, 0.36), burnt, rot=(0, math.radians(90), 0), verts=14)
    join_all("car_wreck")
    export("city/car_wreck.glb")


def barrel(color, name):
    reset()
    m = mat(name, color, 0.6, 0.3)
    ring = mat("ring", (0.2, 0.2, 0.2), 0.5, 0.5)
    cyl("body", 0.3, 0.9, (0, 0, 0.45), m, verts=16)
    for z in (0.25, 0.65):
        cyl("ring", 0.31, 0.05, (0, 0, z), ring, verts=16)
    join_all(name, single_material=False)
    export("city/%s.glb" % name)


def rubble():
    reset()
    s = mat("stone", STONE)
    p = mat("plaster_0", PLASTERS[0])
    for i in range(14):
        r = random.uniform(0.15, 0.5)
        box("r%d" % i, (r * random.uniform(1, 2), r, r * random.uniform(0.5, 1.2)),
            (random.uniform(-0.9, 0.9), random.uniform(-0.9, 0.9), r * 0.3),
            s if i % 3 else p, 0.03, rot=(random.uniform(-0.5, 0.5), random.uniform(-0.5, 0.5), random.uniform(0, 3.1)))
    join_all("rubble")
    export("city/rubble.glb")


def lamp_post():
    reset()
    m = mat("metal_dark", (0.15, 0.16, 0.17), 0.5, 0.6)
    cyl("pole", 0.08, 4.6, (0, 0, 2.3), m, verts=10)
    cyl("base", 0.16, 0.4, (0, 0, 0.2), m, verts=10)
    box("arm", (0.08, 0.9, 0.08), (0, -0.45, 4.5), m, 0.01)
    box("lamp", (0.3, 0.4, 0.15), (0, -0.85, 4.42), mat("lamp", (1.0, 0.85, 0.55), 0.3), 0.03)
    join_all("lamp_post")
    export("city/lamp_post.glb")


# --- Militia soldier (separate parts with joint pivots, for procedural animation) ---------------

def set_origin(obj, point):
    cursor = bpy.context.scene.cursor
    old = cursor.location.copy()
    cursor.location = point
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    cursor.location = old


def part(name, builders, pivot):
    """Builds a body part from several primitives, joins them and puts the origin at the joint."""
    before = set(bpy.context.scene.objects)
    for b in builders:
        b()
    new = [o for o in bpy.context.scene.objects if o not in before]
    bpy.ops.object.select_all(action="DESELECT")
    for o in new:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        o.select_set(True)
    bpy.context.view_layer.objects.active = new[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    set_origin(obj, pivot)
    return obj


def soldier():
    reset()
    cloth = mat("cloth", (0.35, 0.36, 0.32))
    cloth2 = mat("cloth_dark", (0.22, 0.22, 0.20))
    skin = mat("skin", (0.80, 0.60, 0.46))
    gear = mat("gear", (0.12, 0.12, 0.12), 0.6)
    accent = mat("accent", ACCENT)
    metal = mat("metal_dark", (0.15, 0.16, 0.17), 0.5, 0.6)

    hips = part("Hips", [lambda: box("h", (0.36, 0.22, 0.2), (0, 0, 0.95), cloth2, 0.05)], (0, 0, 0.95))
    legs = []
    for side, x in (("L", 0.1), ("R", -0.1)):
        legs.append(part("Leg_" + side, [
            lambda x=x: box("thigh", (0.15, 0.17, 0.46), (x, 0, 0.66), cloth2, 0.05),
            lambda x=x: box("shin", (0.13, 0.15, 0.42), (x, 0.01, 0.25), cloth2, 0.05),
            lambda x=x: box("boot", (0.15, 0.27, 0.13), (x, 0.05, 0.065), gear, 0.04),
            lambda x=x: box("kneepad", (0.15, 0.06, 0.12), (x, 0.09, 0.45), gear, 0.03),
        ], (x, 0, 0.9)))
    torso = part("Torso", [
        lambda: box("chest", (0.42, 0.25, 0.5), (0, 0, 1.28), cloth, 0.07),
        lambda: box("vest", (0.45, 0.29, 0.34), (0, 0.0, 1.27), gear, 0.06),
        lambda: box("pouch1", (0.11, 0.06, 0.1), (-0.12, 0.17, 1.2), cloth2, 0.02),
        lambda: box("pouch2", (0.11, 0.06, 0.1), (0.12, 0.17, 1.2), cloth2, 0.02),
        lambda: box("armband", (0.07, 0.1, 0.08), (0.25, 0.0, 1.38), accent, 0.01),
    ], (0, 0, 1.03))
    head = part("Head", [
        lambda: box("neck", (0.1, 0.1, 0.08), (0, 0, 1.55), skin, 0.02),
        lambda: box("head", (0.22, 0.24, 0.25), (0, 0.01, 1.7), skin, 0.08),
        lambda: box("bandana", (0.235, 0.2, 0.09), (0, 0.04, 1.62), accent, 0.03),
        lambda: box("cap", (0.25, 0.26, 0.08), (0, 0.0, 1.84), cloth, 0.03),
        lambda: box("brim", (0.2, 0.12, 0.025), (0, 0.15, 1.81), cloth, 0.01),
        lambda: box("eyes", (0.16, 0.02, 0.035), (0, 0.135, 1.71), mat("eyes", (0.05, 0.05, 0.05)), 0.0),
    ], (0, 0, 1.52))
    arms = []
    for side, x, fwd in (("L", 0.27, 0.22), ("R", -0.27, 0.12)):
        arms.append(part("Arm_" + side, [
            lambda x=x: box("upper", (0.12, 0.13, 0.3), (x, 0.03, 1.32), cloth, 0.04),
            lambda x=x, fwd=fwd: box("fore", (0.11, 0.3, 0.11), (x * 0.85, 0.03 + fwd, 1.16), cloth, 0.04),
            lambda x=x, fwd=fwd: box("hand", (0.09, 0.1, 0.1), (x * 0.75, 0.2 + fwd, 1.16), skin, 0.03),
        ], (x, 0, 1.45)))
    gun = part("Gun", [
        lambda: box("receiver", (0.07, 0.55, 0.11), (-0.05, 0.42, 1.2), metal, 0.01),
        lambda: box("stock", (0.06, 0.2, 0.1), (-0.05, 0.08, 1.17), mat("wood", WOOD), 0.01),
        lambda: box("mag", (0.05, 0.08, 0.16), (-0.05, 0.38, 1.08), metal, 0.01),
        lambda: cyl("barrel", 0.018, 0.25, (-0.05, 0.8, 1.22), metal, rot=(math.radians(90), 0, 0), verts=8),
    ], (-0.05, 0.2, 1.2))
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(-0.05, 0.93, 1.22))
    muzzle = bpy.context.active_object
    muzzle.name = "Muzzle"
    # Hierarchy: Hips -> Legs, Torso -> Head, Arms, Gun -> Muzzle
    for o in legs + [torso]:
        o.parent = hips
        o.matrix_parent_inverse = hips.matrix_world.inverted()
    for o in arms + [head, gun]:
        o.parent = torso
        o.matrix_parent_inverse = torso.matrix_world.inverted()
    muzzle.parent = gun
    muzzle.matrix_parent_inverse = gun.matrix_world.inverted()
    export("characters/militia_soldier.glb")


# --- Weapons (view models, origin at the grip, barrel along +Y) ---------------------------------

def weapon(name, length, height, body_rgb, accent_rgb, barrel_len, extras):
    reset()
    body = mat(name + "_body", body_rgb, 0.55, 0.3)
    acc = mat(name + "_accent", accent_rgb, 0.5)
    dark = mat("gun_dark", (0.1, 0.1, 0.11), 0.5, 0.5)
    box("receiver", (0.06, length, height), (0, length / 2 - 0.08, 0), body, 0.01)
    box("grip", (0.05, 0.07, 0.14), (0, 0.0, -height / 2 - 0.06), dark, 0.01, rot=(math.radians(15), 0, 0))
    box("rail", (0.065, length * 0.5, 0.02), (0, length * 0.45, height / 2 + 0.01), acc, 0.0)
    cyl("barrel", height * 0.17, barrel_len, (0, length - 0.08 + barrel_len / 2, height * 0.12), dark, rot=(math.radians(90), 0, 0), verts=10)
    for e in extras:
        e(body, acc, dark)
    join_all(name, single_material=False)
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0, length - 0.08 + barrel_len, height * 0.12))
    bpy.context.active_object.name = "Muzzle"
    export("weapons/%s.glb" % name)


def build_weapons():
    weapon("pistol", 0.2, 0.1, (0.2, 0.2, 0.23), (1.0, 0.55, 0.1), 0.05, [])
    weapon("assault_rifle", 0.6, 0.11, (0.24, 0.26, 0.22), (0.95, 0.45, 0.1), 0.16, [
        lambda b, a, d: box("mag", (0.045, 0.07, 0.16), (0, 0.17, -0.12), d, 0.01, rot=(math.radians(-12), 0, 0)),
        lambda b, a, d: box("stock", (0.05, 0.2, 0.09), (0, -0.16, -0.01), b, 0.01),
        lambda b, a, d: box("handguard", (0.07, 0.22, 0.08), (0, 0.42, 0.0), a, 0.01),
        lambda b, a, d: box("sight", (0.03, 0.06, 0.05), (0, 0.15, 0.08), d, 0.005),
    ])
    weapon("shotgun", 0.68, 0.11, (0.35, 0.22, 0.15), (0.9, 0.3, 0.15), 0.12, [
        lambda b, a, d: box("pump", (0.08, 0.2, 0.07), (0, 0.4, -0.07), a, 0.015),
        lambda b, a, d: box("stock", (0.055, 0.25, 0.11), (0, -0.2, -0.03), mat("wood", WOOD), 0.015),
        lambda b, a, d: cyl("tube", 0.02, 0.5, (0, 0.33, -0.05), d, rot=(math.radians(90), 0, 0), verts=8),
    ])
    weapon("lmg", 0.78, 0.15, (0.3, 0.32, 0.3), (0.35, 0.6, 0.9), 0.2, [
        lambda b, a, d: cyl("drum", 0.09, 0.1, (0, 0.25, -0.13), d, rot=(0, math.radians(90), 0), verts=14),
        lambda b, a, d: box("stock", (0.07, 0.24, 0.12), (0, -0.2, -0.01), b, 0.015),
        lambda b, a, d: box("shroud", (0.1, 0.3, 0.1), (0, 0.55, 0.01), a, 0.01),
        lambda b, a, d: box("handle", (0.03, 0.12, 0.05), (0, 0.35, 0.12), d, 0.005),
    ])
    weapon("smg", 0.4, 0.11, (0.18, 0.18, 0.2), (0.4, 1.0, 0.6), 0.08, [
        lambda b, a, d: box("mag", (0.04, 0.06, 0.2), (0, 0.08, -0.15), d, 0.01),
        lambda b, a, d: box("foregrip", (0.04, 0.05, 0.12), (0, 0.24, -0.1), a, 0.01),
        lambda b, a, d: box("stock", (0.03, 0.18, 0.04), (0, -0.16, 0.0), d, 0.005),
    ])
    weapon("sniper", 0.92, 0.12, (0.2, 0.25, 0.3), (0.2, 0.7, 1.0), 0.25, [
        lambda b, a, d: cyl("scope", 0.035, 0.32, (0, 0.28, 0.11), d, rot=(math.radians(90), 0, 0), verts=12),
        lambda b, a, d: cyl("lens", 0.04, 0.02, (0, 0.44, 0.11), a, rot=(math.radians(90), 0, 0), verts=12),
        lambda b, a, d: box("stock", (0.06, 0.28, 0.13), (0, -0.2, -0.02), b, 0.015),
        lambda b, a, d: box("mag", (0.045, 0.08, 0.1), (0, 0.18, -0.1), d, 0.01),
        lambda b, a, d: box("bipod", (0.12, 0.03, 0.03), (0, 0.72, -0.07), d, 0.005),
    ])


# --- Main ------------------------------------------------------------------------------------------

if __name__ == "__main__":
    facade("windows", 0)
    facade("shop", 1)
    facade("ruined", 2)
    sandbags()
    barrier()
    crates()
    car_wreck()
    barrel((0.75, 0.18, 0.12), "barrel_red")
    barrel((0.20, 0.35, 0.55), "barrel_blue")
    rubble()
    lamp_post()
    soldier()
    build_weapons()
    print("CITY KIT DONE")

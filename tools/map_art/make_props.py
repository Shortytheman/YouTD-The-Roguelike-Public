# Models props for the maps in Blender and renders them in the
# look of the painted ones: soft painted shading, dark ink lines.
#
#   blender --background --python tools/map_art/make_props.py -- <out folder> [only=pine_tall,pond] [size=512]
#
# Each prop gives two pictures: <name>_color.png and
# <name>_lines.png (surface directions, to find the ink lines
# in). tools/map_art/paint_props.py turns them into
# art/map/props/<name>.png.
#
# Seen like the map: x runs down to the right, y (towards the
# viewer's left is -y) up to the right, 30 degrees from above.
# One unit is about one meter, a hut is 3 wide.

import math
import os
import random
import sys
import time

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(ARGS[0])
OPTIONS = dict(a.split("=", 1) for a in ARGS[1:])
SIZE = int(OPTIONS.get("size", 512))

PROPS = {}


def prop(function):
    PROPS[function.__name__] = function
    return function


# ---- Materials ----

def node_material(name, build):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    out = t.nodes.new("ShaderNodeOutputMaterial")
    build(t, out)
    return m


def link(t, a, b):
    t.links.new(a, b)


def ramp(t, stops):
    r = t.nodes.new("ShaderNodeValToRGB")
    e = r.color_ramp.elements
    while len(e) < len(stops):
        e.new(0.5)
    for el, (p, c) in zip(e, stops):
        el.position = p
        el.color = (*c, 1)
    return r


def srgb(h):
    h = h.lstrip("#")
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in v)


# Painted surface: three shades by noise, darker in the corners,
# lighter on edges, with moss on what faces up
def paint(name, dark, mid, light, scale=3.0, stretch=(1, 1, 1), moss=None, moss_from=0.55, each=0.25):
    def build(t, out):
        coord = t.nodes.new("ShaderNodeTexCoord")
        mapping = t.nodes.new("ShaderNodeMapping")
        mapping.inputs["Scale"].default_value = stretch
        link(t, coord.outputs["Object"], mapping.inputs["Vector"])
        n = t.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = 5
        link(t, mapping.outputs["Vector"], n.inputs["Vector"])
        # Each stone or plank a bit different
        attr = t.nodes.new("ShaderNodeAttribute")
        attr.attribute_name = "shade"
        add = t.nodes.new("ShaderNodeMath")
        add.operation = "MULTIPLY_ADD"
        add.inputs[1].default_value = each
        link(t, attr.outputs["Fac"], add.inputs[0])
        link(t, n.outputs["Fac"], add.inputs[2])
        r = ramp(t, [(0.32, srgb(dark)), (0.52, srgb(mid)), (0.75, srgb(light))])
        link(t, add.outputs[0], r.inputs["Fac"])
        color = r.outputs["Color"]
        if moss:
            geo = t.nodes.new("ShaderNodeNewGeometry")
            sep = t.nodes.new("ShaderNodeSeparateXYZ")
            link(t, geo.outputs["Normal"], sep.inputs[0])
            n2 = t.nodes.new("ShaderNodeTexNoise")
            n2.inputs["Scale"].default_value = 2.2
            link(t, coord.outputs["Object"], n2.inputs["Vector"])
            s = t.nodes.new("ShaderNodeMath")
            s.operation = "MULTIPLY_ADD"
            s.inputs[1].default_value = 0.6
            link(t, sep.outputs["Z"], s.inputs[0])
            link(t, n2.outputs["Fac"], s.inputs[2])
            mr = ramp(t, [(moss_from + 0.2, (0, 0, 0)), (moss_from + 0.32, (1, 1, 1))])
            link(t, s.outputs[0], mr.inputs["Fac"])
            mc = ramp(t, [(0.35, srgb(moss[0])), (0.65, srgb(moss[1]))])
            link(t, n.outputs["Fac"], mc.inputs["Fac"])
            mix = t.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            link(t, mr.outputs["Color"], mix.inputs[0])
            link(t, color, mix.inputs[6])
            link(t, mc.outputs["Color"], mix.inputs[7])
            color = mix.outputs[2]
        ao = t.nodes.new("ShaderNodeAmbientOcclusion")
        ao.inputs["Distance"].default_value = 0.5
        ao.samples = 8
        ar = ramp(t, [(0.25, (0.22, 0.2, 0.26)), (0.85, (1, 1, 1))])
        link(t, ao.outputs["AO"], ar.inputs["Fac"])
        mul = t.nodes.new("ShaderNodeMix")
        mul.data_type = "RGBA"
        mul.blend_type = "MULTIPLY"
        mul.inputs[0].default_value = 1
        link(t, color, mul.inputs[6])
        link(t, ar.outputs["Color"], mul.inputs[7])
        d = t.nodes.new("ShaderNodeBsdfDiffuse")
        link(t, mul.outputs[2], d.inputs["Color"])
        link(t, d.outputs[0], out.inputs["Surface"])
    return node_material(name, build)


# Leaves: shaded like the whole ball of leaves they're on
def leaf_paint(name, dark, mid, light):
    def build(t, out):
        shade = t.nodes.new("ShaderNodeAttribute")
        shade.attribute_name = "shade"
        r = ramp(t, [(0.0, srgb(dark)), (0.5, srgb(mid)), (1.0, srgb(light))])
        link(t, shade.outputs["Fac"], r.inputs["Fac"])
        normal = t.nodes.new("ShaderNodeAttribute")
        normal.attribute_name = "ball"
        d = t.nodes.new("ShaderNodeBsdfDiffuse")
        link(t, r.outputs["Color"], d.inputs["Color"])
        link(t, normal.outputs["Vector"], d.inputs["Normal"])
        link(t, d.outputs[0], out.inputs["Surface"])
    return node_material(name, build)


def glow_paint(name, color, strength=2.0):
    def build(t, out):
        e = t.nodes.new("ShaderNodeEmission")
        e.inputs["Color"].default_value = (*srgb(color), 1)
        e.inputs["Strength"].default_value = strength
        link(t, e.outputs[0], out.inputs["Surface"])
    return node_material(name, build)


def materials():
    global STONE, STONE_LIGHT, ROCK, WOOD, WOOD_DARK, IRON, DARK, BARK, EARTH, WATER
    STONE = paint("stone", "#4a4d57", "#6f747e", "#a2a6a8", 4, moss=("#3a4128", "#5f6a40"), moss_from=0.72)
    STONE_LIGHT = paint("stone_light", "#5b5a58", "#8b877d", "#bdb6a4", 4, moss=("#3a4128", "#5f6a40"), moss_from=0.78)
    ROCK = paint("rock", "#4a4c52", "#686b72", "#8f9294", 2.2, stretch=(2.4, 2.4, 0.7), each=0.18, moss=("#363d26", "#5a653d"), moss_from=0.62)
    WOOD = paint("wood", "#4b3320", "#7a5535", "#a87c50", 5, stretch=(0.7, 0.7, 5), each=0.4)
    WOOD_DARK = paint("wood_dark", "#33251b", "#54402e", "#7a6046", 5, stretch=(5, 5, 0.8), each=0.3)
    IRON = paint("iron", "#22242a", "#3a3e46", "#6a7078", 5)
    DARK = paint("dark", "#08070a", "#0d0c11", "#15131a", 2)
    BARK = paint("bark", "#2f2620", "#53443a", "#7d6a58", 6, stretch=(3, 3, 0.6))
    EARTH = paint("earth", "#33291f", "#4c3e2f", "#66553f", 3, moss=("#353b24", "#525d38"), moss_from=0.5)
    WATER = paint("water", "#121d20", "#1a2c30", "#294347", 1.6)


# ---- Shapes ----

def new_object(name, bm, material, shade=None, smooth=False):
    me = bpy.data.meshes.new(name)
    if shade is not None:
        layer = bm.faces.layers.float.new("shade") if "shade" not in bm.faces.layers.float else bm.faces.layers.float["shade"]
        for f in bm.faces:
            f[layer] = shade
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = smooth
    return ob


def box(at, size, material, rng, turn=(0, 0, 0), bevel=0.04, rough=0.02):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + Vector([rng.uniform(-rough, rough) for _ in range(3)])
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.3), segments=2, affect="EDGES")
    m = Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X")
    bm.transform(m)
    return new_object("box", bm, material, rng.uniform(-0.5, 0.5))


# A rock with flat facets: the hull of random points
def rock(at, size, rng, material=None, points=26, turn=None):
    bm = bmesh.new()
    for _ in range(points):
        d = Vector([rng.gauss(0, 1) for _ in range(3)]).normalized() * rng.uniform(0.86, 1.0)
        bm.verts.new((d.x * size[0], d.y * size[1], max(d.z, -0.35) * size[2]))
    hull = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    bmesh.ops.delete(bm, geom=list({g for g in hull["geom_interior"] + hull["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
    # Chips and ledges
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1)
    for v in bm.verts:
        v.co *= 1 + rng.uniform(-0.045, 0.045)
    if turn:
        bm.transform(Matrix.Rotation(turn[0], 4, "X") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[2], 4, "Z"))
    bm.transform(Matrix.Translation(at))
    if at[2] == 0:
        # Flat where it meets the ground
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, -1), clear_outer=True)
    return new_object("rock", bm, material or ROCK, rng.uniform(-0.4, 0.4))


# A round branch or post through points: [(position, radius)]
def tube(points, material, sides=8, shade=0.0, rough=0.0, rng=None):
    bm = bmesh.new()
    rings = []
    for i, (p, r) in enumerate(points):
        p = Vector(p)
        a = Vector(points[max(i - 1, 0)][0])
        b = Vector(points[min(i + 1, len(points) - 1)][0])
        q = (b - a).normalized().to_track_quat("Z", "Y")
        ring = []
        for k in range(sides):
            w = k / sides * math.tau
            rr = r * (1 + (rng.uniform(-rough, rough) if rng else 0))
            ring.append(bm.verts.new(p + q @ Vector((math.cos(w) * rr, math.sin(w) * rr, 0))))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    bm.faces.new(rings[-1])
    bm.faces.new(rings[0][::-1])
    return new_object("tube", bm, material, shade, True)


def ball(at, size, material, turn=(0, 0, 0), smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
    m = Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ Matrix.Diagonal((*size, 1))
    bm.transform(m)
    return new_object("ball", bm, material, 0.0, smooth)


# Leaves given as [(position, along, out, length, width, shade,
# ball normal)]
def leaves(items, material):
    verts, faces, shades, normals = [], [], [], []
    for p, along, out, length, width, shade, normal in items:
        side = along.cross(out)
        side = side.normalized() if side.length > 1e-4 else Vector((1, 0, 0))
        i = len(verts)
        verts += [p, p + along * length * 0.45 + side * width * 0.5, p + along * length, p + along * length * 0.45 - side * width * 0.5]
        faces.append((i, i + 1, i + 2, i + 3))
        shades.append(shade)
        normals += [normal] * 4
    me = bpy.data.meshes.new("leaves")
    me.from_pydata(verts, [], faces)
    a = me.attributes.new("shade", "FLOAT", "FACE")
    a.data.foreach_set("value", shades)
    b = me.attributes.new("ball", "FLOAT_VECTOR", "POINT")
    b.data.foreach_set("vector", [c for n in normals for c in n])
    ob = bpy.data.objects.new("leaves", me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(material)
    return ob


# Balls of leaves: [(center, radius)]
def crown(balls, material, rng, per_area=170, length=0.27, width=0.2, squash=0.85, inside=("#16210f", "#1f2d16", "#2a3b1d")):
    items = []
    lowest = min(c[2] - r for c, r in balls)
    highest = max(c[2] + r for c, r in balls)
    for c, r in balls:
        c = Vector(c)
        inside = bpy.data.materials.get("leaf_inside") or paint("leaf_inside", *inside, 3)
        ball(c, (r * 0.86, r * 0.86, r * 0.86 * squash), inside)
        for _ in range(int(per_area * r * r * 4)):
            d = Vector([rng.gauss(0, 1) for _ in range(3)]).normalized()
            lump = 1 + 0.16 * noise.noise(d * 2.6 + c * 3)
            p = c + Vector((d.x, d.y, d.z * squash)) * r * lump * rng.uniform(0.86, 1.03)
            down = (Vector((0, 0, -1)) + d * 0.9 + Vector([rng.uniform(-0.5, 0.5) for _ in range(3)])).normalized()
            height = (p.z - lowest) / (highest - lowest)
            shade = 0.12 + 0.5 * height + 0.2 * d.z + rng.uniform(-0.16, 0.16)
            items.append((p, down, d, length * rng.uniform(0.7, 1.25), width * rng.uniform(0.8, 1.2), max(0, min(1, shade)), (d + Vector((0, 0, 0.15))).normalized()))
    return leaves(items, material)


def tree_trunk(height, radius, rng, lean=(0.1, 0.0), roots=6):
    top = Vector((lean[0], lean[1], height))
    points = []
    for i in range(7):
        t = i / 6
        p = top * t + Vector((math.sin(t * 5 + 1) * 0.07, math.cos(t * 4) * 0.06, 0)) * height * 0.3
        points.append((p, radius * (1.25 - 0.55 * t + 0.6 * (1 - t) ** 6)))
    tube(points, BARK, 10, rough=0.1, rng=rng)
    for i in range(roots):
        a = i / roots * math.tau + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        tube([(d * radius * 0.6 + Vector((0, 0, radius * 1.3)), radius * 0.42), (d * radius * 1.7 + Vector((0, 0, radius * 0.4)), radius * 0.3), (d * radius * 3.0, radius * 0.1)], BARK, 7)
    return points[-1][0]


# ---- Props ----

def _pine(rng, height, width, tiers, colors):
    needle = leaf_paint("needle", *colors)
    tree_trunk(height * 0.35, height * 0.045, rng, (0.03, 0.02), 5)
    tube([((0, 0, 0), height * 0.045), ((0, 0, height * 0.9), 0.02)], BARK, 7)
    dark = paint("pine_inside", "#14231b", "#1b3025", "#243d2f", 3)
    items = []
    for i in range(tiers):
        t = i / (tiers - 1)
        z = height * (0.17 + 0.74 * t)
        r = width * (1 - t) ** 0.85 + 0.1
        drop = height * 0.17 * (1 - t * 0.45)
        # The dark middle of the tier
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, segments=14, radius1=r * 0.72, radius2=0.03, depth=drop * 1.5, cap_ends=True)
        bm.transform(Matrix.Translation((0, 0, z + drop * 0.45)))
        new_object("tier", bm, dark, 0, True)
        boughs = int(9 + 13 * (1 - t))
        for k in range(boughs):
            a = k / boughs * math.tau + rng.uniform(-0.15, 0.15) + i
            rr = r * rng.uniform(0.82, 1.12)
            out = Vector((math.cos(a), math.sin(a), 0))
            for s in range(34):
                u = rng.uniform(0.12, 1)
                p = out * rr * u + Vector((0, 0, z + drop * (1 - u) ** 0.8 - 0.05 * u))
                swing = rng.uniform(-1, 1)
                p += out.cross(Vector((0, 0, 1))) * swing * rr * 0.17 * u
                along = (out + out.cross(Vector((0, 0, 1))) * swing * 0.8 + Vector((0, 0, -0.75 + rng.uniform(-0.2, 0.2)))).normalized()
                shade = 0.15 + 0.45 * u + 0.25 * t + rng.uniform(-0.15, 0.15)
                items.append((p, along, Vector((0, 0, 1)), height * 0.055 * rng.uniform(0.7, 1.3), height * 0.018, max(0, min(1, shade)), (out + Vector((0, 0, 0.75))).normalized()))
    leaves(items, needle)


@prop
def pine_tall(rng):
    _pine(rng, 6.4, 1.75, 9, ("#1d3329", "#38574a", "#6a8a6c"))


@prop
def pine_small(rng):
    _pine(rng, 4.2, 1.5, 7, ("#22382a", "#446349", "#7d9a6c"))


@prop
def leafy_tree(rng):
    top = tree_trunk(2.5, 0.27, rng, (0.15, -0.1))
    for d in ((1.0, 0.3, 0.9), (-0.8, 0.6, 1.0), (0.2, -1.0, 0.8), (-0.4, -0.6, 1.2)):
        tube([(top * 0.8, 0.15), (top + Vector(d) * 0.6, 0.1), (top + Vector(d) * 1.2, 0.05)], BARK, 7)
    crown([((0, 0, 4.4), 1.35), ((1.15, 0.35, 3.8), 0.95), ((-1.1, 0.5, 3.85), 1.0), ((0.3, -1.2, 3.65), 1.0), ((-0.75, -0.85, 3.5), 0.85), ((0.6, 0.9, 4.5), 0.85)],
        leaf_paint("leaf", "#25361d", "#4c6433", "#94a35c"), rng)


@prop
def autumn_tree(rng):
    top = tree_trunk(2.7, 0.24, rng, (-0.2, 0.1))
    for d in ((0.9, 0.2, 1.0), (-0.9, 0.4, 0.9), (0.1, -0.9, 1.0)):
        tube([(top * 0.8, 0.14), (top + Vector(d) * 0.6, 0.09), (top + Vector(d) * 1.2, 0.04)], BARK, 7)
    crown([((-0.1, 0, 4.7), 1.15), ((0.95, 0.2, 4.0), 0.9), ((-1.05, 0.3, 4.0), 0.9), ((0.1, -1.0, 3.8), 0.9), ((0, 0.6, 5.3), 0.7)],
        leaf_paint("autumn", "#4a2718", "#96582f", "#d29a55"), rng, inside=("#2c140c", "#431f10", "#5a2b14"))


@prop
def bush(rng):
    crown([((0, 0, 0.45), 0.7), ((0.65, 0.15, 0.35), 0.5), ((-0.55, 0.35, 0.35), 0.5), ((0.05, -0.6, 0.3), 0.5), ((-0.5, -0.4, 0.28), 0.42)],
        leaf_paint("bush", "#203122", "#435a36", "#86985a"), rng, per_area=330, length=0.18, width=0.14)


def _blades(rng, count, spread, height, width, material, lean=0.5):
    items = []
    for _ in range(count):
        a = rng.uniform(0, math.tau)
        d = Vector((math.cos(a), math.sin(a), 0))
        p = d * spread * math.sqrt(rng.random())
        out = (d * rng.uniform(0.1, lean) + Vector((0, 0, 1))).normalized()
        h = height * rng.uniform(0.55, 1.1)
        for s in range(2):
            along = (out + d * 0.35 * s).normalized()
            items.append((p + (out * h * 0.5 if s else Vector()), along, Vector((1, -1, 0.4)).normalized(), h * 0.62, width, 0.2 + 0.45 * s + rng.uniform(-0.15, 0.2), Vector((-0.3, -0.5, 0.8)).normalized()))
    return leaves(items, material)


@prop
def grass_tuft(rng):
    _blades(rng, 70, 0.42, 0.85, 0.075, leaf_paint("grass", "#2a361f", "#596a3a", "#a0ab68"), 0.75)


@prop
def flowers(rng):
    _blades(rng, 55, 0.5, 0.5, 0.07, leaf_paint("grass", "#2a361f", "#596a3a", "#a0ab68"), 0.7)
    petal = leaf_paint("petal", "#6f7fb0", "#a9b8e0", "#e8ecff")
    heart = glow_paint("heart", "#f0c860", 0.9)
    for _ in range(9):
        a, r = rng.uniform(0, math.tau), 0.5 * math.sqrt(rng.random())
        p = Vector((math.cos(a) * r, math.sin(a) * r, rng.uniform(0.4, 0.68)))
        up = Vector((0.45, -0.45, 0.75)).normalized()
        q = up.to_track_quat("Z", "Y")
        items = []
        for k in range(5):
            w = k / 5 * math.tau
            items.append((p, (q @ Vector((math.cos(w), math.sin(w), 0.15))).normalized(), up, 0.14, 0.12, rng.uniform(0.45, 1), up))
        leaves(items, petal)
        ball(p + up * 0.02, (0.035,) * 3, heart)


@prop
def reeds(rng):
    _blades(rng, 46, 0.4, 1.5, 0.07, leaf_paint("reed", "#2f3a22", "#66723f", "#a8ae70"), 0.35)
    for _ in range(7):
        a, r = rng.uniform(0, math.tau), 0.3 * math.sqrt(rng.random())
        x, y, h = math.cos(a) * r, math.sin(a) * r, rng.uniform(1.2, 1.7)
        tube([((x, y, 0), 0.018), ((x * 1.3, y * 1.3, h), 0.014)], WOOD_DARK, 5)
        tube([((x * 1.3, y * 1.3, h - 0.08), 0.03), ((x * 1.31, y * 1.31, h), 0.055), ((x * 1.33, y * 1.33, h + 0.2), 0.05), ((x * 1.34, y * 1.34, h + 0.25), 0.02)], WOOD_DARK, 7)


# Stones and grass where rocks meet the ground, along the screen:
# sideways from -width to width, in front at depth
def _rock_foot(rng, width, depth):
    for _ in range(int(width * 9)):
        x, s = rng.uniform(-width, width), rng.uniform(0.09, 0.26)
        y = -depth * math.sqrt(max(0, 1 - (x / width) ** 2)) + rng.uniform(-0.15, 0.25)
        rock(Vector((0.7 * x - 0.7 * y, 0.7 * x + 0.7 * y, 0)), (s, s, s * 0.9), rng, points=12)
    for _ in range(int(width * 5)):
        x = rng.uniform(-width, width)
        y = -depth * math.sqrt(max(0, 1 - (x / width) ** 2)) + rng.uniform(-0.2, 0.1)
        blades = _blades(rng, 16, 0.16, 0.42, 0.06, leaf_paint("grass", "#2a361f", "#4d5c34", "#87925a"), 0.7)
        blades.location = (0.7 * x - 0.7 * y, 0.7 * x + 0.7 * y, 0)


@prop
def cliff_wide(rng):
    for x, y, w, h in ((-1.5, 0.9, 0.9, 2.1), (-0.4, 0.8, 1.05, 3.0), (0.9, 0.7, 0.95, 2.4), (1.9, 0.5, 0.75, 1.5), (-2.3, 0.6, 0.65, 1.2),
            (-0.95, -0.1, 0.7, 1.5), (0.35, -0.2, 0.75, 1.7), (1.35, -0.25, 0.6, 1.0), (-1.75, -0.2, 0.5, 0.75), (-0.2, -0.85, 0.5, 0.6), (0.8, -0.85, 0.4, 0.42), (2.3, -0.25, 0.38, 0.4)):
        # Along the screen: sideways is x + y
        p = Vector((0.7 * x - 0.7 * -y, 0.7 * x + 0.7 * y, 0))
        rock(p, (w, w, h), rng, points=22, turn=(rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), rng.uniform(0, 6)))
    _rock_foot(rng, 2.5, 1.35)


@prop
def cliff_tall(rng):
    for x, y, w, h in ((-0.35, 0.4, 0.9, 3.7), (0.55, 0.3, 0.75, 2.7), (-1.1, 0.1, 0.6, 2.0), (1.2, 0.0, 0.5, 1.3), (0.05, -0.45, 0.6, 1.4), (-0.7, -0.55, 0.42, 0.7), (0.75, -0.6, 0.36, 0.5), (-1.5, -0.4, 0.3, 0.4)):
        p = Vector((0.7 * x - 0.7 * -y, 0.7 * x + 0.7 * y, 0))
        rock(p, (w, w, h), rng, points=20, turn=(rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08), rng.uniform(0, 6)))
    _rock_foot(rng, 1.55, 0.95)


# A wall of single bricks along x or y, its top broken off
def _brick_wall(rng, start, along_x, length, top, thick=0.42, material=None, window=None):
    brick, row = 0.62, 0.3
    for j in range(20):
        z = j * row
        shift = (j % 2) * brick * 0.5
        u = -shift
        while u < length:
            a, b = max(u, 0), min(u + brick, length)
            middle = (a + b) / 2
            u += brick
            if b - a < 0.12 or z + row > top(middle) + rng.uniform(-0.12, 0.12):
                continue
            if window and window[0] < middle < window[1] and window[2] < z + row / 2 < window[3]:
                continue
            at = Vector((middle, 0, z + row / 2)) if along_x else Vector((0, middle, z + row / 2))
            size = (b - a - 0.025, thick, row - 0.025) if along_x else (thick, b - a - 0.025, row - 0.025)
            box(Vector(start) + at + Vector([rng.uniform(-0.02, 0.02) for _ in range(3)]), size, material or STONE_LIGHT, rng, bevel=0.045, rough=0.02)


def _debris(rng, spots, material=None):
    for x, y, s in spots:
        box((x, y, s * 0.4), (s, s * rng.uniform(0.6, 1), s * 0.7), material or STONE_LIGHT, rng, (rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, 3)), 0.05, 0.05)


@prop
def broken_wall(rng):
    _brick_wall(rng, (-2.0, 0, 0), True, 4.0, lambda u: 2.0 - 0.42 * u + 0.35 * math.sin(u * 2.6 + 0.5), window=(0.75, 1.45, 0.75, 1.5))
    _debris(rng, ((0.6, -0.6, 0.35), (1.3, -0.75, 0.25), (1.75, -0.45, 0.4), (-0.7, -0.65, 0.24), (2.3, 0.2, 0.3)))


@prop
def broken_corner(rng):
    _brick_wall(rng, (-1.5, 1.3, 0), True, 3.0, lambda u: 2.5 - 0.62 * u + 0.25 * math.sin(u * 4))
    _brick_wall(rng, (-1.5, -1.6, 0), False, 2.9, lambda u: 0.6 + 0.62 * u + 0.25 * math.sin(u * 5))
    _debris(rng, ((0.2, 0.3, 0.4), (-0.5, -0.6, 0.3), (1.0, -0.1, 0.28), (0.7, -0.8, 0.22), (-0.2, -1.2, 0.35)))


@prop
def ruined_tower(rng):
    radius, row, count = 1.45, 0.34, 17
    for j in range(16):
        z = j * row
        for k in range(count):
            a = (k + (j % 2) * 0.5) / count * math.tau
            # Broken away towards the viewer's right
            top = 4.6 + 1.0 * math.cos(a - 2.6) - 1.5 * max(0, math.cos(a + 0.35)) + 0.3 * math.sin(a * 5)
            if z + row > top + rng.uniform(-0.15, 0.15):
                continue
            facing = (a + math.radians(75)) % math.tau
            if min(facing, math.tau - facing) < 0.3 and z < 1.45:
                continue
            r = radius * (1.1 - 0.09 * min(z, 2) / 2) if z > 0.3 else radius * 1.16
            box((math.cos(a) * r, math.sin(a) * r, z + row / 2), (0.42, math.tau * r / count - 0.03, row - 0.03), STONE, rng, (0, 0, a), 0.05, 0.02)
    # Darkness inside
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, segments=20, radius1=1.32, radius2=1.2, depth=2.4, cap_ends=True)
    bm.transform(Matrix.Translation((0, 0, 1.2)))
    new_object("inside", bm, DARK, 0, True)
    _debris(rng, ((1.7, -1.2, 0.4), (2.1, -0.5, 0.3), (0.9, -2.0, 0.3), (2.0, 0.5, 0.35), (-0.4, -2.0, 0.22)), STONE)


@prop
def gargoyle(rng):
    # Pedestal
    box((0, 0, 0.16), (1.75, 1.75, 0.32), STONE, rng, bevel=0.05)
    box((0, 0, 0.75), (1.35, 1.35, 0.9), STONE, rng, bevel=0.06)
    box((0, 0, 1.28), (1.65, 1.65, 0.22), STONE, rng, bevel=0.06)
    parts = []
    B = lambda at, size, turn=(0, 0, 0): parts.append(ball(at, size, STONE, turn))
    # Crouching, looking down to the viewer's left (-y)
    B((0, 0.22, 2.0), (0.42, 0.5, 0.55), (0.5, 0, 0))
    B((0, -0.05, 2.45), (0.46, 0.4, 0.42), (0.3, 0, 0))
    B((0, -0.4, 2.85), (0.27, 0.32, 0.27))
    B((0, -0.66, 2.75), (0.17, 0.2, 0.14))
    for s in (-1, 1):
        B((s * 0.42, 0.12, 1.75), (0.2, 0.5, 0.28), (0.35, 0, s * 0.3))
        B((s * 0.46, -0.28, 1.5), (0.17, 0.32, 0.13))
        B((s * 0.4, -0.32, 2.2), (0.13, 0.15, 0.42), (-0.25, 0, 0))
        B((s * 0.36, -0.48, 1.75), (0.11, 0.13, 0.38), (0.15, 0, 0))
        B((s * 0.36, -0.56, 1.45), (0.15, 0.22, 0.09))
        parts.append(tube([((s * 0.16, -0.32, 3.02), 0.08), ((s * 0.3, -0.24, 3.25), 0.06), ((s * 0.34, -0.36, 3.45), 0.015)], STONE, 7))
        parts.append(tube([((s * 0.24, -0.36, 2.9), 0.07), ((s * 0.45, -0.28, 2.98), 0.01)], STONE, 6))
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    m = body.modifiers.new("r", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = 0.045
    m.use_smooth_shade = True
    d = body.modifiers.new("d", "DECIMATE")
    d.ratio = 0.12
    # Wings, half open
    for s in (-1, 1):
        root = Vector((s * 0.28, 0.25, 2.55))
        joint = root + Vector((s * 0.55, 0.35, 1.05))
        tips = [joint + Vector(v) for v in ((s * 0.75, 0.15, 0.35), (s * 1.0, 0.3, -0.55), (s * 0.7, 0.35, -1.25), (s * 0.25, 0.3, -1.55))]
        tube([(root, 0.1), (joint, 0.07)], STONE, 7)
        bm = bmesh.new()
        order = [root, joint, tips[0]]
        for a, b in zip(tips, tips[1:]):
            order += [(a + b) / 2 * 0.72 + joint * 0.28, b]
        verts = [bm.verts.new(p) for p in order]
        center = bm.verts.new((root + joint * 1.4 + tips[2] * 0.6) / 3 + Vector((0, 0.08, 0)))
        for a, b in zip(verts, verts[1:] + verts[:1]):
            bm.faces.new((a, b, center))
        ob = new_object("wing", bm, STONE, 0, True)
        so = ob.modifiers.new("s", "SOLIDIFY")
        so.thickness = 0.07
        for t in tips:
            tube([(joint, 0.055), (joint.lerp(t, 0.5) + Vector((0, 0, 0.06)), 0.045), (t, 0.02)], STONE, 6)
    glow = glow_paint("eye", "#ff5a2a", 3)
    for s in (-1, 1):
        ball((s * 0.12, -0.66, 2.9), (0.045,) * 3, glow)


@prop
def lamp_post(rng):
    box((0, 0, 0.12), (0.5, 0.5, 0.24), STONE, rng)
    tube([((0, 0, 0.2), 0.085), ((0.02, 0, 1.4), 0.07), ((0, 0, 2.75), 0.065)], WOOD_DARK, 7, rng=rng, rough=0.08)
    tube([((0, 0.06, 2.6), 0.045), ((0, -0.62, 2.62), 0.04)], WOOD_DARK, 6)
    tube([((0, 0, 2.15), 0.035), ((0, -0.4, 2.58), 0.035)], WOOD_DARK, 6)
    y = -0.55
    tube([((0, y, 2.6), 0.015), ((0, y, 2.42), 0.015)], IRON, 5)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, segments=6, radius1=0.2, radius2=0.03, depth=0.16, cap_ends=True)
    bm.transform(Matrix.Translation((0, y, 2.36)))
    new_object("cap", bm, IRON, 0)
    ball((0, y, 2.12), (0.1, 0.1, 0.15), glow_paint("lamp", "#ffb040", 4))
    for k in range(6):
        a = k / 6 * math.tau
        x, yy = math.cos(a) * 0.15, math.sin(a) * 0.15
        tube([((x, y + yy, 1.94), 0.017), ((x, y + yy, 2.3), 0.017)], IRON, 5)
    tube([((0, y, 1.88), 0.17), ((0, y, 1.95), 0.17)], IRON, 6)


@prop
def fence(rng):
    for i in range(4):
        x = -1.65 + i * 1.1
        h = rng.uniform(0.95, 1.15)
        tube([((x, 0, 0), 0.09), ((x + rng.uniform(-0.05, 0.05), 0, h), 0.075), ((x, 0, h + 0.1), 0.02)], WOOD_DARK, 7, rng.uniform(-0.3, 0.3), 0.08, rng)
    for i, (a, b) in enumerate(((-1.75, -0.45), (-0.65, 0.65), (0.45, 1.75))):
        for z in (0.42, 0.78):
            if i == 2 and z > 0.5:
                # A broken rail
                tube([((a, -0.09, z), 0.05), ((a + 0.5, -0.1, z - 0.1), 0.04)], WOOD_DARK, 6)
                tube([((b, -0.08, z - 0.05), 0.05), ((a + 0.75, -0.25, 0.05), 0.045)], WOOD_DARK, 6)
                continue
            tube([((a, -0.09, z + rng.uniform(-0.05, 0.05)), 0.055), ((b, -0.09, z + rng.uniform(-0.05, 0.05)), 0.05)], WOOD_DARK, 6, rng.uniform(-0.3, 0.3))


@prop
def mine_entrance(rng):
    for x, y, w, h in ((0, 1.35, 1.9, 2.9), (-1.7, 1.2, 1.2, 2.0), (1.6, 1.3, 1.25, 2.2), (-1.75, 0.1, 0.8, 1.2), (1.75, 0.15, 0.85, 1.35), (-2.5, 0.6, 0.7, 0.8), (2.5, 0.7, 0.65, 0.8), (0.1, 0.9, 1.3, 2.75)):
        rock((x, y, 0), (w, w * 0.85, h), rng, points=24, turn=(0, 0, rng.uniform(0, 6)))
    # Opening towards -y
    box((0, -0.05, 0.85), (1.5, 0.5, 1.75), DARK, rng, bevel=0)
    for s in (-1, 1):
        box((s * 0.85, -0.38, 0.95), (0.26, 0.3, 1.9), WOOD, rng, (0, s * -0.05, 0), 0.03)
    box((0, -0.4, 1.95), (2.3, 0.34, 0.28), WOOD, rng, (0, 0.03, 0), 0.03)
    box((0, -0.36, 2.2), (1.7, 0.3, 0.2), WOOD, rng, (0, -0.03, 0), 0.03)
    # Rails
    for s in (-1, 1):
        box((s * 0.32, -1.0, 0.07), (0.07, 1.7, 0.07), IRON, rng, bevel=0.01, rough=0.005)
    for i in range(5):
        box((0, -0.45 - i * 0.33, 0.03), (1.0, 0.14, 0.06), WOOD_DARK, rng, bevel=0.01)
    _debris(rng, ((1.2, -1.2, 0.3), (-1.2, -1.0, 0.35), (1.55, -0.8, 0.22), (-1.6, -0.7, 0.2)), ROCK)


@prop
def pond(rng):
    # Flat water with a bank of stones and reeds
    def edge(a):
        return 1.0 + 0.13 * math.sin(a * 2 + 1) + 0.09 * math.sin(a * 3 + 2) + 0.05 * math.sin(a * 5)
    for name, grow, z, material in (("bank", 1.16, 0.02, EARTH), ("water", 0.98, 0.05, WATER)):
        bm = bmesh.new()
        verts = [bm.verts.new((math.cos(k / 48 * math.tau) * 2.3 * edge(k / 48 * math.tau) * grow, math.sin(k / 48 * math.tau) * 2.0 * edge(k / 48 * math.tau) * grow, z)) for k in range(48)]
        bm.faces.new(verts)
        new_object(name, bm, material, 0)
    # Light on the water
    shine = glow_paint("shine", "#7fa5a8", 0.5)
    for x, y, w in ((-0.7, 0.4, 0.5), (0.4, -0.3, 0.7), (0.9, 0.7, 0.35), (-0.9, -0.6, 0.4), (0.0, 0.95, 0.3)):
        bm = bmesh.new()
        verts = [bm.verts.new(Vector((x, y, 0.06)) + Vector((0.7, 0.7, 0)) * math.cos(k / 14 * math.tau) * w + Vector((0.7, -0.7, 0)) * math.sin(k / 14 * math.tau) * 0.022) for k in range(14)]
        bm.faces.new(verts)
        new_object("shine", bm, shine, 0)
    for k in range(26):
        a = k / 26 * math.tau + rng.uniform(-0.1, 0.1)
        if rng.random() < 0.25:
            continue
        s = rng.uniform(0.13, 0.32)
        r = edge(a) * rng.uniform(1.04, 1.12)
        rock((math.cos(a) * 2.3 * r, math.sin(a) * 2.0 * r, 0), (s, s, s * 0.75), rng, points=14)
    pad = leaf_paint("pad", "#24401f", "#446a30", "#7a9a4a")
    for x, y, r in ((-1.1, 0.35, 0.24), (-0.75, 0.0, 0.18), (1.2, -0.45, 0.24), (0.9, -0.85, 0.17), (-0.2, 1.2, 0.2)):
        up = Vector((0, 0, 1))
        cut = rng.uniform(0, 6)
        leaves([(Vector((x, y, 0.07 + 0.002 * k)), Vector((math.cos(cut + k / 16 * 5.6), math.sin(cut + k / 16 * 5.6), 0)), -up, r, r * 0.95, 0.45 + 0.1 * (k % 3), up) for k in range(17)], pad)
    reed = leaf_paint("reed", "#2f3a22", "#66723f", "#a8ae70")
    for x, y in ((-1.9, 1.3), (-2.3, 0.6), (1.3, 1.85), (2.3, -0.9)):
        before = set(bpy.data.objects)
        _blades(rng, 22, 0.28, 1.15, 0.065, reed, 0.35)
        for o in set(bpy.data.objects) - before:
            o.location = (x, y, 0)


# ---- Pictures ----

def setup():
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 32
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 3
    s.render.film_transparent = True
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    s.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.54, 0.62, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.85


def light():
    # From the upper left of the screen, warm; a cool one from
    # the right for the shadow side
    for direction, strength, color in (((0.35, 0.75, -1.1), 3.6, (1, 0.93, 0.8)), ((-0.8, 0.5, -0.4), 0.5, (0.6, 0.72, 1))):
        d = bpy.data.lights.new("sun", "SUN")
        d.energy = strength
        d.color = color
        d.angle = 0.25
        o = bpy.data.objects.new("sun", d)
        o.rotation_euler = Vector(direction).to_track_quat("-Z", "Y").to_euler()
        bpy.context.collection.objects.link(o)


def camera():
    # Fits everything, seen like the map
    e = math.radians(30)
    back = Vector((math.cos(e) * 0.7071, -math.cos(e) * 0.7071, math.sin(e)))
    rotation = back.to_track_quat("Z", "Y")
    right, up = rotation @ Vector((1, 0, 0)), rotation @ Vector((0, 1, 0))
    graph = bpy.context.evaluated_depsgraph_get()
    xs, ys = [], []
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        ev = o.evaluated_get(graph)
        me = ev.to_mesh()
        for v in me.vertices:
            p = o.matrix_world @ v.co
            xs.append(p.dot(right))
            ys.append(p.dot(up))
        ev.to_mesh_clear()
    c = bpy.data.cameras.new("c")
    c.type = "ORTHO"
    c.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * 1.08
    o = bpy.data.objects.new("c", c)
    o.rotation_euler = rotation.to_euler()
    o.location = right * (max(xs) + min(xs)) / 2 + up * (max(ys) + min(ys)) / 2 + back * 50
    c.clip_end = 200
    bpy.context.collection.objects.link(o)
    bpy.context.scene.camera = o


def lines_material():
    def build(t, out):
        geo = t.nodes.new("ShaderNodeNewGeometry")
        half = t.nodes.new("ShaderNodeVectorMath")
        half.operation = "MULTIPLY_ADD"
        half.inputs[1].default_value = (0.5, 0.5, 0.5)
        half.inputs[2].default_value = (0.5, 0.5, 0.5)
        link(t, geo.outputs["Normal"], half.inputs[0])
        e = t.nodes.new("ShaderNodeEmission")
        link(t, half.outputs[0], e.inputs["Color"])
        link(t, e.outputs[0], out.inputs["Surface"])
    return node_material("lines", build)


def main():
    only = OPTIONS.get("only", "")
    names = only.split(",") if only else list(PROPS)
    os.makedirs(OUT, exist_ok=True)
    for name in names:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        setup()
        materials()
        start = time.time()
        PROPS[name](random.Random(name))
        camera()
        light()
        s = bpy.context.scene
        s.render.resolution_x = s.render.resolution_y = SIZE
        s.render.filepath = os.path.join(OUT, name + "_color.png")
        bpy.ops.render.render(write_still=True)
        # No ink lines between single leaves
        for o in [o for o in s.objects if o.name.startswith("leaves")]:
            o.hide_render = True
        bpy.context.view_layer.material_override = lines_material()
        s.view_settings.view_transform = "Raw"
        s.cycles.samples = 4
        s.cycles.use_denoising = False
        s.render.filepath = os.path.join(OUT, name + "_lines.png")
        bpy.ops.render.render(write_still=True)
        print("PROP", name, "%.1f s" % (time.time() - start), flush=True)


main()

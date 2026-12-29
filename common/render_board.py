# Copyright 2026 Alex Garcia
# SPDX-License-Identifier: Apache-2.0
"""Renders our model of a board with Cycles. Blender 5.3, without a window:

  Blender -b --factory-startup -P render_board.py -- <model.board.gz> <output folder> [size=1024] [samples=1024] [view=large|small|below|file]

With "file" it renders nothing and writes <board>.blend: the board in its studio, with camera and light. A picture made from that has no shadow, as that is worked out here.

The model is made by the board's program (see main.swift) and has all that belongs to one board: parts, colours, printed layer, cameras. It writes <board>-<view>-<size>.png
(transparent, with the shadow), and what Cycles gave for the board alone as .exr. The light and the camera are those of Studio.metal and Studio.swift; what Blender adds are
the surfaces.
"""
import gzip, json, math, os, struct, sys, zlib
import bpy
import numpy as np

given = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(given) < 2: sys.exit("usage: ... -- <model.board.gz> <output folder> [size] [samples] [view]")
MODEL, OUT = os.path.abspath(given[0]), os.path.abspath(given[1]); SIZE = int(given[2]) if len(given) > 2 else 1024; SAMPLES = int(given[3]) if len(given) > 3 else 1024; VIEW = given[4] if len(given) > 4 else "large"; AS_FILE = VIEW == "file"; VIEW = "large" if AS_FILE else VIEW; BOARD = os.path.basename(MODEL).split(".")[0]
os.makedirs(OUT, exist_ok=True)

# --- the model
with gzip.open(MODEL) as f:
    head = json.loads(f.readline()); n, tw, th = head["triangles"], head["width"], head["height"]
    take = lambda count, kind: np.frombuffer(f.read(count * np.dtype(kind).itemsize), kind)
    places, normals, kinds = take(n * 9, "<f4").reshape(-1, 3), take(n * 9, "<f4").reshape(-1, 3), take(n, "<u4")
    prints = {"printed": [take(tw * th * 4, "u1").reshape(th, tw, 4) for _ in range(2)]}       # colours and heights
    if head.get("below"): prints["printedBelow"] = [take(tw * th * 4, "u1").reshape(th, tw, 4) for _ in range(2)]
# In the studio every board stands about equally large, so that light, shadow and lens are the same for all. In a file one unit is a millimetre instead: whatever is a length is multiplied by U.
U = 1.0 / head["scale"] if AS_FILE else 1.0; FAR = 520.0 * U      # 520 as in Studio.swift
places = places * np.float32(U); W, D = (v * U for v in head["board"]); FOOT, THICK, CORNER = head["foot"] * U, head["thickness"] * U, head["corner"] * U
VIEWS = {name: (v[0], v[1] * U, tuple(k * U for k in v[2:5])) for name, v in head["views"].items()}      # degrees above the table, millimetres across, the middle
CLOSE, BEHIND = head.get("close", 0.0), head.get("behind", 1.0)       # seen from near; strength of the light behind
if VIEW not in VIEWS: print("this board has no view", VIEW); sys.exit(0)
BELOW = VIEW == "below"       # the board lies turned over on the table
EXPOSURE, around = head.get("exposure", 1.06), head["views"][VIEW][5]
if around not in (0, 180): sys.exit("only from the front and from behind")
turn = lambda a: np.stack([a[:, 0], -a[:, 2], a[:, 1]], 1) * ([-1, -1, 1] if around else [1, 1, 1])       # Blender's z is up; seen from the other side the model turns, not the studio
places, normals = turn(places), turn(normals)

scene = bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
scene.render.engine = "CYCLES"; cycles = scene.cycles
try:
    preferences = bpy.context.preferences.addons["cycles"].preferences; preferences.compute_device_type = "METAL"; preferences.get_devices()
    for d in preferences.devices: d.use = d.type == "METAL"
    cycles.device = "GPU"; print("device:", [d.name for d in preferences.devices if d.use])
except Exception as e: print("no Metal, the processor does it:", e)

# --- surfaces
def put(node, name, value):
    if name in node.inputs: node.inputs[name].default_value = value
    else: print("this Blender has no input", name, "in", node.bl_idname)
class Surface:
    """A Principled surface and short words for the nodes before it."""
    def __init__(self, name):
        self.m = bpy.data.materials.new(name)
        try: self.m.use_nodes = True
        except AttributeError: pass
        self.t = self.m.node_tree; self.t.nodes.clear(); self.b = self.node("ShaderNodeBsdfPrincipled"); self.o = self.node("ShaderNodeOutputMaterial"); self.link(self.b.outputs[0], self.o.inputs["Surface"])
        self.g = self.node("ShaderNodeNewGeometry"); self.bumps = None; self.place, self.up = self.g.outputs["Position"], self.g.outputs["Normal"]
        if AS_FILE or BELOW: own = self.node("ShaderNodeTexCoord"); self.place, self.up = own.outputs["Object"], own.outputs["Normal"]      # so that the board can be moved and turned over
    def node(self, kind, **values):
        k = self.t.nodes.new(kind)
        for a, v in values.items(): setattr(k, a, v)
        return k
    def link(self, a, b): self.t.links.new(a, b)
    def math(self, what, a, b=None, c=None, clamp=False):
        k = self.node("ShaderNodeMath", operation=what, use_clamp=clamp)
        for i, v in enumerate((a, b, c)):
            if v is None: continue
            if isinstance(v, (int, float)): k.inputs[i].default_value = v
            else: self.link(v, k.inputs[i])
        return k.outputs[0]
    def noise(self, size, detail=2.0, rough=0.5, stretch=(1, 1, 1)):
        """0 to 1, with spots of about `size` millimetres; stretch makes strokes of them."""
        p = self.node("ShaderNodeMapping"); self.link(self.place, p.inputs["Vector"]); p.inputs["Scale"].default_value = [1.0 / (size * U * s) for s in stretch]
        k = self.node("ShaderNodeTexNoise"); self.link(p.outputs[0], k.inputs["Vector"]); put(k, "Scale", 1.0); put(k, "Detail", detail); put(k, "Roughness", rough); return k.outputs[0]
    def bump(self, height, millimetres, strength=1.0):
        k = self.node("ShaderNodeBump"); put(k, "Strength", strength); put(k, "Distance", millimetres * U); self.link(height, k.inputs["Height"])
        if self.bumps: self.link(self.bumps, k.inputs["Normal"])
        self.bumps = k.outputs[0]; self.link(self.bumps, self.b.inputs["Normal"])
        if "Coat Normal" in self.b.inputs: self.link(self.bumps, self.b.inputs["Coat Normal"])
    def edge(self, radius):
        """1 on edges, 0 on faces."""
        k = self.node("ShaderNodeBevel"); k.samples = 6; put(k, "Radius", radius * U); d = self.node("ShaderNodeVectorMath", operation="DOT_PRODUCT"); self.link(k.outputs[0], d.inputs[0]); self.link(self.g.outputs["Normal"], d.inputs[1])
        return self.math("MULTIPLY", self.math("SUBTRACT", 1.0, d.outputs["Value"], clamp=True), 5.0, clamp=True)
    def mix(self, a, b, share):
        k = self.node("ShaderNodeMix", data_type="RGBA"); self.link(share, k.inputs["Factor"]) if not isinstance(share, float) else put(k, "Factor", share)
        for i, v in ((6, a), (7, b)):
            if isinstance(v, (tuple, list)): k.inputs[i].default_value = (*v[:3], 1)
            else: self.link(v, k.inputs[i])
        return k.outputs[2]
    def rough(self, middle, *parts):
        v = middle
        for source, amount in parts: v = self.math("ADD", v, self.math("MULTIPLY", self.math("SUBTRACT", source, 0.5), amount))
        self.link(self.math("MAXIMUM", v, 0.03), self.b.inputs["Roughness"])

def surface(name, given):
    s = Surface(name); c = tuple(given["color"]); put(s.b, "Base Color", (*c, 1)); put(s.b, "Metallic", given["metal"]); put(s.b, "Roughness", given["rough"])
    if name in ("steel", "lid", "can"):          # rolled nickel sheet: not quite flat, fine strokes along the rolling, edges a little brighter and rubbed
        long = (14.0, 0.10, 0.10) if name == "steel" else (0.10, 14.0, 0.10) if name == "lid" else (1, 1, 1)
        strokes = s.noise(1.0 if name != "can" else 0.10, 3.0, 0.6, long); clouds = s.noise(3.5, 2.0); grain = s.noise(0.05, 1.0)
        s.rough({"steel": 0.20, "lid": 0.25, "can": 0.27}[name], (strokes, 0.10 + 0.14 * CLOSE), (clouds, 0.05), (grain, 0.05))
        s.bump(s.noise(7.0, 1.0), {"steel": 0.10, "lid": 0.04, "can": 0.06}[name]); s.bump(strokes, 0.0012 + 0.0016 * CLOSE); s.bump(grain, 0.0010 if name != "can" else 0.0025)
        e = s.edge(0.10); s.link(s.mix(c, tuple(min(1.0, v * 1.12) for v in c), e), s.b.inputs["Base Color"])
    elif name in ("pin", "gold", "tin"):
        s.rough(given["rough"], (s.noise(0.5, 2.0), 0.12)); s.bump(s.noise(0.35, 2.0), 0.012 if name == "tin" else 0.004)
    elif name in ("chip", "plastic", "resistor", "carrier", "dark", "coil"):      # pressed resin with its fine grain
        size, depth = (0.10, 0.007) if name == "chip" else (0.14, 0.005); g = s.noise(size, 3.0, 0.65)
        s.rough({"chip": 0.50, "plastic": 0.42, "resistor": 0.30, "coil": 0.34}.get(name, given["rough"]), (g, 0.16), (s.noise(3.0, 1.0), 0.06)); s.bump(g, depth)
        s.link(s.mix(c, tuple(min(1.0, v * 1.7 + 0.01) for v in c), s.math("MULTIPLY", s.edge(0.07), 0.45)), s.b.inputs["Base Color"])
    elif name in ("cream", "brown", "blue", "white", "body"):
        g = s.noise(0.2, 2.0); s.rough(given["rough"], (g, 0.10)); s.bump(g, 0.004)
        if name == "white": put(s.b, "Subsurface Weight", 0.12); put(s.b, "Subsurface Radius", (0.6, 0.45, 0.3)); put(s.b, "Subsurface Scale", 0.6 * U)
    elif name in ("case", "key", "seam", "gap", "rubber"):       # moulded, with a very fine grain; the keys a little smoother, and light goes a short way into them
        g = s.noise(0.09, 2.0); s.rough(given["rough"], (g, 0.10), (s.noise(6.0, 1.0), 0.05)); s.bump(g, 0.0016 if name == "case" else 0.0009)
        if name in ("case", "key"): put(s.b, "Subsurface Weight", 0.18); put(s.b, "Subsurface Radius", (0.5, 0.45, 0.4)); put(s.b, "Subsurface Scale", 0.35 * U)
    elif name == "clear":
        put(s.b, "Transmission Weight", 0.8); put(s.b, "IOR", 1.49); s.rough(0.16, (s.noise(0.4, 2.0), 0.10))
    elif name.startswith("light"):               # a clear switch with a lamp in it: brighter in its middle than at its corners
        deep = s.noise(0.7, 2.0); lamp = s.math("MULTIPLY", s.math("ADD", 0.55, s.math("MULTIPLY", deep, 0.9)), given["glow"]); put(s.b, "Emission Color", (*c, 1)); s.link(lamp, s.b.inputs["Emission Strength"])
        put(s.b, "Transmission Weight", 0.35); s.rough(0.18, (deep, 0.10)); put(s.b, "Coat Weight", 0.5); put(s.b, "Coat Roughness", 0.08)
    elif name in ("greenLight", "amberLight"):
        put(s.b, "Emission Color", (*c, 1)); put(s.b, "Emission Strength", given["glow"]); put(s.b, "Coat Weight", 0.6)
    elif name == "resin":                        # milky and a little see-through; darker amber towards the hole
        xyz = s.node("ShaderNodeSeparateXYZ"); s.link(s.place, xyz.inputs[0]); hx, hy = (v * U for v in head["hole"]); far = [s.math("SUBTRACT", s.math("ABSOLUTE", xyz.outputs[a]), h) for a, h in (("X", hx), ("Y", hy))]
        out = s.node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP"); scale = head["scale"] * U; s.link(s.math("SQRT", s.math("ADD", s.math("POWER", s.math("ABSOLUTE", far[0]), 2.0), s.math("POWER", s.math("ABSOLUTE", far[1]), 2.0))), out.inputs["Value"])
        for a, v in (("From Min", 1.3 * scale), ("From Max", 2.3 * scale), ("To Min", 0.0), ("To Max", 1.0)): put(out, a, v)
        cloud = s.noise(1.6, 3.0, 0.6); milk = s.mix((0.62, 0.38, 0.045), (0.76, 0.56, 0.15), cloud); s.link(s.mix((0.42, 0.20, 0.018), milk, out.outputs[0]), s.b.inputs["Base Color"])
        s.rough(0.30, (cloud, 0.12), (s.noise(0.25, 2.0), 0.08)); s.bump(cloud, 0.03); s.bump(s.noise(0.3, 2.0), 0.006); put(s.b, "Coat Weight", 0.35); put(s.b, "Coat Roughness", 0.12)
        put(s.b, "Subsurface Weight", 0.55); put(s.b, "Subsurface Radius", (1.0, 0.55, 0.12)); put(s.b, "Subsurface Scale", 0.9 * U)
    elif name in ("board", "edge"):              # glass fibre between two green coats, and the thin lines of copper in it
        xyz = s.node("ShaderNodeSeparateXYZ"); s.link(s.place, xyz.inputs[0]); z = s.math("SUBTRACT", xyz.outputs["Z"], FOOT); layers = THICK / 5; up = s.node("ShaderNodeSeparateXYZ"); s.link(s.up, up.inputs[0])
        inside = s.math("MULTIPLY", s.math("MULTIPLY", s.math("GREATER_THAN", z, 0.15 * U), s.math("LESS_THAN", z, THICK - 0.16 * U)), s.math("LESS_THAN", s.math("ABSOLUTE", up.outputs["Z"]), 0.5))
        layer = s.math("ABSOLUTE", s.math("SUBTRACT", s.math("FRACT", s.math("DIVIDE", s.math("SUBTRACT", z, 0.02 * U), layers)), 0.5)); line = s.math("MULTIPLY", s.math("GREATER_THAN", layer, 0.44 - 0.05 * CLOSE), 0.45 + 0.35 * CLOSE)
        fibre = s.noise(0.5, 3.0, 0.6, (1, 1, 0.12)); core = s.mix(s.mix((0.36, 0.43, 0.075), (0.50, 0.58, 0.13), fibre), tuple(v * (1 - 0.45 * CLOSE) for v in (0.26, 0.29, 0.06)), line); s.link(s.mix(tuple(head["coat"]), core, inside), s.b.inputs["Base Color"])
        s.rough(0.45, (fibre, 0.2)); s.bump(fibre, 0.006); put(s.b, "Subsurface Weight", 0.10); put(s.b, "Subsurface Radius", (0.4, 0.8, 0.2)); put(s.b, "Subsurface Scale", 0.5 * U)
    elif name in prints:                      # copper under a clear green coat: gloss on top, soft below, the pattern a little raised
        colours, heights = prints[name]; side, more = (-1.0, " below") if name == "printedBelow" else (1.0, "")       # from below left and right change places
        def picture(name, pixels, data):
            i = bpy.data.images.new(name + more, tw, th, alpha=True, is_data=data); i.pixels.foreach_set((pixels[::-1].astype(np.float32) / 255).ravel()); i.pack(); k = s.node("ShaderNodeTexImage", image=i, interpolation="Cubic" if data else "Linear", extension="EXTEND"); return k
        xyz = s.node("ShaderNodeSeparateXYZ"); s.link(s.place, xyz.inputs[0]); at = s.node("ShaderNodeCombineXYZ"); s.link(s.math("DIVIDE", s.math("ADD", s.math("MULTIPLY", xyz.outputs["X"], side) if side < 0 else xyz.outputs["X"], W/2), W), at.inputs[0]); s.link(s.math("DIVIDE", s.math("ADD", xyz.outputs["Y"], D/2), D), at.inputs[1])
        c8 = colours.astype(np.int16); is_gold = (c8[..., 0] > 200) & (c8[..., 2] < 140); mask = np.zeros_like(colours); mask[..., :3] = (is_gold * 255)[..., None]; mask[..., 3] = 255
        shown, raised, metal = picture("colours", colours, False), picture("heights", heights, True), picture("gold", mask, True)
        for k in (shown, raised, metal): s.link(at.outputs[0], k.inputs["Vector"])
        s.link(s.mix(shown.outputs["Color"], tuple(head["tint"]), s.math("MULTIPLY", s.noise(9.0, 2.0), 0.16)), s.b.inputs["Base Color"])
        gold = s.math("GREATER_THAN", metal.outputs["Color"], 0.5); s.link(s.math("MULTIPLY", gold, head["ringMetal"]), s.b.inputs["Metallic"]); s.rough(0.42, (s.noise(0.3, 2.0), 0.12))
        put(s.b, "Coat Roughness", 0.10); put(s.b, "Coat IOR", 1.5); s.link(s.math("SUBTRACT", 1.0, s.math("MULTIPLY", gold, 0.8)), s.b.inputs["Coat Weight"]) if "Coat Weight" in s.b.inputs else None
        s.bump(raised.outputs["Color"], 0.030); s.bump(s.noise(1.2, 2.0), 0.006)
        clear = s.node("ShaderNodeBsdfTransparent"); hole = s.node("ShaderNodeMixShader"); s.link(s.math("GREATER_THAN", shown.outputs["Alpha"], 0.5), hole.inputs[0]); s.link(clear.outputs[0], hole.inputs[1]); s.link(s.b.outputs[0], hole.inputs[2]); s.link(hole.outputs[0], s.o.inputs["Surface"])
    return s.m

def joined(name, corners, corner_normals, material):
    """The same with corners that triangles share, for somebody who works on it: smaller, and connected."""
    places_, number = np.unique(np.round(corners, 5) + 0.0, axis=0, return_inverse=True); three = number.reshape(-1, 3)
    good = (three[:, 0] != three[:, 1]) & (three[:, 1] != three[:, 2]) & (three[:, 0] != three[:, 2]); three, own = three[good], corner_normals.reshape(-1, 3, 3)[good]
    a, b, c = (places_[three[:, i]] for i in range(3)); inside = (np.cross(b - a, c - a) * own.sum(1)).sum(1) < 0; three[inside] = three[inside][:, [0, 2, 1]]; own[inside] = own[inside][:, [0, 2, 1]]
    m = bpy.data.meshes.new(name); m.from_pydata(places_.tolist(), [], three.tolist()); m.polygons.foreach_set("use_smooth", np.ones(len(three), dtype=bool)); m.materials.append(material)
    m.normals_split_custom_set(own.reshape(-1, 3).astype(np.float32).tolist()); m.update(); o = bpy.data.objects.new(name, m); scene.collection.objects.link(o); return o
def mesh(name, corners, corner_normals, material):
    if AS_FILE and corner_normals is not None: return joined(name, corners, corner_normals, material)
    k = len(corners); m = bpy.data.meshes.new(name); m.vertices.add(k); m.vertices.foreach_set("co", corners.astype(np.float32).ravel()); m.loops.add(k); m.loops.foreach_set("vertex_index", np.arange(k, dtype=np.int32)); m.polygons.add(k // 3); m.polygons.foreach_set("loop_start", np.arange(0, k, 3, dtype=np.int32))
    m.update(calc_edges=True); m.polygons.foreach_set("use_smooth", np.ones(k // 3, dtype=bool)); m.materials.append(material)
    if corner_normals is not None: m.normals_split_custom_set_from_vertices(corner_normals.astype(np.float32).tolist())
    m.update(); o = bpy.data.objects.new(name, m); scene.collection.objects.link(o); return o
parts = []
for i, given_material in enumerate(head["materials"]):
    mine = np.repeat(kinds == i, 3)
    if mine.any(): parts.append(mesh(given_material["name"], places[mine], normals[mine], surface(given_material["name"], given_material)))
print(n, "triangles in", len(parts), "parts")
if BELOW:
    HIGH = float(places[:, 2].max())
    for o in parts: o.rotation_euler = (0, math.pi, 0); o.location = (0, 0, HIGH)

# --- the room: the same light as in Studio.metal, on the inside of a large ball. It has a size, so that a flat sheet shows a gradient.
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
rows, columns = 256, 512; tall, round_ = np.meshgrid(np.linspace(0, math.pi, rows + 1), np.linspace(0, 2 * math.pi, columns, endpoint=False), indexing="ij")
d = np.stack([np.sin(tall) * np.cos(round_), np.sin(tall) * np.sin(round_), np.cos(tall)], -1).reshape(-1, 3); up, side, front = d[:, 2], d[:, 0], -d[:, 1]
light = 0.20 + 0.22 * step(-0.2, 0.9, up) + 0.95 * BEHIND * step(0.26, 0.56, up) * (1 - step(0.60, 0.80, up)) * step(0.1, -0.35, front) * (1 - 0.65 * step(0.05, 0.60, np.abs(side + 0.10)))
light += 4.2 * step(0.70, 0.90, up) * (1 - step(0.30, 0.62, np.abs(side))) + 0.75 * step(0.15, 0.6, front) * step(0.05, 0.4, up) * (1 - step(0.45, 0.9, np.abs(side))) + 0.9 * step(0.14, 0.0, np.abs(np.abs(side) - 0.80)) * step(0.0, 0.3, up)
a = np.arange(rows)[:, None] * columns + np.arange(columns); b = np.arange(rows)[:, None] * columns + (np.arange(columns) + 1) % columns; faces = np.stack([a, b, b + columns, a + columns], -1).reshape(-1, 4)
ball = bpy.data.meshes.new("room"); ball.from_pydata(((d * 105 + [0, 0, 5]) * U).tolist(), [], faces.tolist()); glow = ball.color_attributes.new("light", "FLOAT_COLOR", "POINT")
glow.data.foreach_set("color", (np.stack([0.985 * light, 0.995 * light, 1.012 * light, np.ones_like(light)], 1)).astype(np.float32).ravel())
shine = Surface("light"); emit = shine.node("ShaderNodeEmission"); read = shine.node("ShaderNodeAttribute", attribute_name="light"); shine.link(read.outputs["Color"], emit.inputs["Color"]); shine.link(emit.outputs[0], shine.o.inputs["Surface"])
try: shine.m.cycles.emission_sampling = "NONE"        # large and soft: found soon enough by the rays themselves
except Exception as e: print("emission_sampling:", e)
ball.materials.append(shine.m); room = bpy.data.objects.new("room", ball); scene.collection.objects.link(room); room.visible_camera = False
world = bpy.data.worlds.new("none"); scene.world = world
try: world.use_nodes = True; world.node_tree.nodes["Background"].inputs[1].default_value = 0
except Exception: world.color = (0, 0, 0)

# --- the table: gives light back, darker further out, and is not in the picture itself
table_material = Surface("table"); far = table_material.node("ShaderNodeVectorMath", operation="LENGTH"); table_material.link(table_material.place, far.inputs[0]); fall = table_material.node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
for name, v in (("From Min", 24.0 * U), ("From Max", 105.0 * U), ("To Min", 0.78), ("To Max", 0.26)): put(fall, name, v)
table_material.link(far.outputs["Value"], fall.inputs["Value"]); table_material.link(fall.outputs[0], table_material.b.inputs["Base Color"]); put(table_material.b, "Roughness", 1.0); put(table_material.b, "Specular IOR Level", 0.0)
sheet = bpy.data.meshes.new("table"); sheet.from_pydata([(-400 * U, -400 * U, 0), (400 * U, -400 * U, 0), (400 * U, 400 * U, 0), (-400 * U, 400 * U, 0)], [], [(0, 1, 2, 3)]); sheet.materials.append(table_material.m); table = bpy.data.objects.new("table", sheet); scene.collection.objects.link(table)

# --- the camera: a long lens, straight in front of the sockets
lift, across, (mx, my, mz) = VIEWS[VIEW]; lift = math.radians(lift); camera = bpy.data.cameras.new("camera"); camera.sensor_fit = "HORIZONTAL"; camera.angle = 2 * math.atan(across / 2 / FAR); camera.clip_start, camera.clip_end = 0.1 * U, 5000 * U
eye = bpy.data.objects.new("camera", camera); eye.location = (mx, -mz - FAR * math.cos(lift), my + FAR * math.sin(lift)); eye.rotation_euler = (math.pi / 2 - lift, 0, 0); scene.collection.objects.link(eye); scene.camera = eye

r = scene.render; r.resolution_x = r.resolution_y = SIZE; r.resolution_percentage = 100; r.film_transparent = True; r.image_settings.file_format = "OPEN_EXR"; r.image_settings.color_mode = "RGBA"; r.image_settings.color_depth = "32"; r.use_compositing = False; r.use_sequencer = False
cycles.max_bounces = 16; cycles.diffuse_bounces = 8; cycles.glossy_bounces = 12; cycles.transmission_bounces = 8; cycles.transparent_max_bounces = 16; cycles.caustics_reflective = False; cycles.caustics_refractive = False; cycles.sample_clamp_indirect = 6; cycles.use_adaptive_sampling = True; cycles.adaptive_threshold = 0.004; cycles.pixel_filter_type = "BLACKMAN_HARRIS"; cycles.filter_width = 1.3; cycles.seed = 1
if AS_FILE:
    for name, those in ((BOARD, parts), ("studio", [room, table, eye])):
        group = bpy.data.collections.new(name); scene.collection.children.link(group)
        for o in those: scene.collection.objects.unlink(o); group.objects.link(o)
    whole = bpy.data.objects.new(BOARD, None); whole.empty_display_type = "PLAIN_AXES"; whole.empty_display_size = 20; bpy.data.collections[BOARD].objects.link(whole)      # to move the board by
    for o in parts: o.parent = whole
    table.visible_camera = False; cycles.samples = SAMPLES; cycles.use_denoising = True
    units = scene.unit_settings; units.system = "METRIC"; units.scale_length = 0.001; units.length_unit = "MILLIMETERS"
    scene.view_settings.view_transform = "Standard"; scene.view_settings.exposure = math.log2(EXPOSURE)      # near to the curve below, but bright spots are cut off
    r.image_settings.file_format = "PNG"; r.image_settings.color_depth = "16"; r.filepath = "//" + BOARD + ".png"
    note = bpy.data.texts.new("Licence"); note.write("A model of our own. Copyright 2026 Alex Garcia, CC BY 4.0, https://github.com/pitayaOS/BoardModels\n")
    bpy.data.orphans_purge(do_recursive=True)
    outside = [i.name for i in bpy.data.images if i.source == "FILE" and not i.packed_file] + [l.filepath for l in bpy.data.libraries]
    if outside: sys.exit(f"needs files from outside: {outside}")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, BOARD + ".blend"), compress=True, relative_remap=True); print("written:", BOARD + ".blend"); sys.exit(0)
def render(name, samples, denoise):
    cycles.samples = samples; cycles.use_denoising = denoise
    if denoise:
        try: cycles.denoiser = "OPENIMAGEDENOISE"; cycles.denoising_input_passes = "RGB_ALBEDO_NORMAL"; cycles.denoising_prefilter = "ACCURATE"
        except Exception as e: print("denoiser:", e)
    r.filepath = os.path.join(OUT, name + ".exr"); bpy.ops.render.render(write_still=True); i = bpy.data.images.load(r.filepath); i.colorspace_settings.is_data = True; i.alpha_mode = "CHANNEL_PACKED"
    p = np.empty(SIZE * SIZE * 4, np.float32); i.pixels.foreach_get(p); return p.reshape(SIZE, SIZE, 4)[::-1]
table.visible_camera = False; seen = render(f"{BOARD}-{VIEW}-{SIZE}", SAMPLES, True)

# --- the shadow: worked out, not rendered, so that it has no grain and no edge of its own
# SHADOW BEGIN
def shadow(size, view, far, board, corner, side=0.0):
    """How dark the table is in each pixel: a narrow dark line under the board, and a faint soft one that ends a short way in front and hardly shows at the sides."""
    lift, across, (mx, my, mz) = view; lift = math.radians(lift); half = across / 2 / far; at = ((np.arange(size) + 0.5) / size * 2 - 1) * half; u, v = np.meshgrid(at, -at)
    eye = (mx, -mz - far * math.cos(lift), my + far * math.sin(lift)); down = v * math.cos(lift) - math.sin(lift); t = np.where(down < 0, -eye[2] / np.minimum(down, -1e-6), np.inf)
    x = eye[0] + t * u; y = eye[1] + t * (math.cos(lift) + v * math.sin(lift)); w, d = board; r = 0.3 * corner       # so far inside, as the corners are round
    def beyond(side, front, back):      # 0 below the board, 1 where this shadow ends: so many millimetres at the sides, in front, behind. Grows with the distance in every direction.
        ex = np.maximum(np.abs(x) - (w / 2 - r), 0) / (side + r); ey = np.where(y < 0, np.maximum(-y - (d / 2 - r), 0) / (front + r), np.maximum(y - (d / 2 - r), 0) / (back + r)); return np.clip(np.hypot(ex, ey), 0, 1)
    near, soft = 1 - beyond(max(1.6, side), 2.4, 0.8), 1 - beyond(max(3.6, side * 1.8), 13.0, 1.5)
    return np.where(np.isfinite(t), 0.46 * near ** 2 * (3 - 2 * near) + 0.26 * soft ** 3, 0)[..., None]
def shadow_below():
    """The board stands on its highest parts, so its shadow is faint and wide, and dark only where these touch the table."""
    lift, across, (mx, my, mz) = VIEWS[VIEW]; lift = math.radians(lift); half = across / 2 / FAR; at = ((np.arange(SIZE) + 0.5) / SIZE * 2 - 1) * half; u, v = np.meshgrid(at, -at)
    eye = (mx, -mz - FAR * math.cos(lift), my + FAR * math.sin(lift)); down = v * math.cos(lift) - math.sin(lift); t = np.where(down < 0, -eye[2] / np.minimum(down, -1e-6), np.inf); x = eye[0] + t * u; y = eye[1] + t * (math.cos(lift) + v * math.sin(lift))
    def dark(points, inside, outside):      # 1 below these points, 0 so many millimetres beyond them
        (x0, y0), (x1, y1) = points.min(0), points.max(0); away = np.hypot(np.maximum(np.maximum(x0 + inside - x, x - x1 + inside), 0), np.maximum(np.maximum(y0 + inside - y, y - y1 + inside), 0)); k = 1 - np.clip(away / (inside + outside), 0, 1); return k * k * (3 - 2 * k)
    over = places[:, :2] * [-1, 1]; high = places[:, 2]; free = 1 - 0.18 * dark(over, 9, 10)
    for low, strength, wide in ((1.0, 0.42, 2.5), (4.0, 0.22, 7.0)):        # what is within so many millimetres of the table, in clusters from left to right
        near = over[high > high.max() - low]; order = np.argsort(near[:, 1]); near = near[order]; cuts = np.nonzero(np.diff(near[:, 1]) > 1.5)[0] + 1
        for group in np.split(near, cuts): free = free * (1 - strength * dark(group, 0.8, wide))
    i = np.minimum(np.arange(SIZE), SIZE - 1 - np.arange(SIZE)) / (0.05 * SIZE); rim = np.clip(np.minimum.outer(i, i), 0, 1)       # nothing at the picture's border
    return np.where(np.isfinite(t), (1 - free) * rim * rim * (3 - 2 * rim), 0)[..., None]
# SHADOW END
under = head.get("under") or (W, D, 0.0); missing = shadow_below() if BELOW else shadow(SIZE, VIEWS[VIEW], FAR, tuple(under[:2]), CORNER, under[2])

# --- the picture: the same curve from light to colour as Studio.swift, the board over its shadow
def curve(v): x = np.maximum(v, 0) * EXPOSURE; k = 0.55; z = np.where(x < k, x, k + (1 - k) * (1 - np.exp(-(np.maximum(x, k) - k) / (1 - k)))); return np.where(z <= 0.0031308, z * 12.92, 1.055 * np.maximum(z, 1e-9) ** (1 / 2.4) - 0.055)
cover = np.clip(seen[..., 3:4], 0, 1); cover = np.where(cover < 0.002, 0, cover); own = curve(seen[..., :3] / np.maximum(cover, 1e-4))
alpha = cover + (1 - cover) * missing; colour = np.where(alpha > 0, own * cover / np.maximum(alpha, 1e-6), 0)
eight = (np.clip(np.concatenate([colour, alpha], 2), 0, 1) * 255 + 0.5).astype(np.uint8)
chunk = lambda name, data: struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))
path = os.path.join(OUT, f"{BOARD}-{VIEW}-{SIZE}.png")
with open(path, "wb") as f: f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)) + chunk(b"sRGB", b"\0") + chunk(b"IDAT", zlib.compress(b"".join(b"\0" + row.tobytes() for row in eight), 9)) + chunk(b"IEND", b""))
print("written:", path, "board covers", round(float(cover.mean()), 3), "brightest", round(float(seen[..., :3].max()), 2))
border = max(int(eight[0, :, 3].max()), int(eight[-1, :, 3].max()), int(eight[:, 0, 3].max()), int(eight[:, -1, 3].max())); only = np.where(cover[..., 0] == 0, eight[..., 3], 0); high = np.nonzero(only.any(1))[0]; whole = np.nonzero((cover[..., 0] > 0.5).any(1))[0]
print("alpha at the four borders:", border, "| shadow in rows", (int(high.min()), int(high.max())) if len(high) else None, "| board in rows", (int(whole.min()), int(whole.max())), "| cut off to white:", int(((eight[..., :3] >= 254).all(2) & (eight[..., 3] > 250)).sum()), "pixels")

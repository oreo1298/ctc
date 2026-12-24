# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Build a realistic, dressed figure from Blender's CC0 base mesh.
blender -b --factory-startup -P people.py -- BUNDLE.blend OUT.glb knight|king PREVIEW.png"""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
src, out, who, preview = sys.argv[sys.argv.index("--") + 1:]
random.seed(4 if who == "king" else 9)
KING = who == "king"
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
B = "GEO-body_male_realistic"
with bpy.data.libraries.load(src) as (a, b):
    b.objects = [B, B + ".eye.L", B + ".eye.R"]
body = bpy.data.objects[B]
for o in b.objects:
    S.collection.objects.link(o)
body.location = (0, 0, 0)
bpy.context.view_layer.update()
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))

def bake(o, level=None):
    for m in o.modifiers:
        if m.type == "MULTIRES":
            m.levels = m.render_levels = level
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    me.transform(o.matrix_world)
    n = bpy.data.objects.new(o.name + "_b", me); S.collection.objects.link(n)
    return n
full = bake(body, 2)
eyes = [bake(bpy.data.objects[B + ".eye." + s]) for s in "LR"]
for o in [body] + [bpy.data.objects[B + ".eye." + s] for s in "LR"]:
    bpy.data.objects.remove(o)

SH = Vector((0.165, 0.0, 1.385))
def arm_pose(p):
    """Bring the arms down from the A-pose."""
    s = 1 if p.x > 0 else -1
    q = Vector((abs(p.x), p.y, p.z))
    k = smooth(0.15, 0.25, q.x) * smooth(0.62, 0.8, q.z + q.x * 0.9)
    if k > 0:
        r = Matrix.Rotation(math.radians(17) * k, 3, "Y")
        q = SH + r @ (q - SH)
        f = smooth(0.0, 0.5, (SH.z - 0.23 - q.z)) * math.radians(38 if (KING and s < 0) else 14)
        el = Vector((0.27, 0.0, 1.13))
        if q.z < 1.2 and q.x > 0.17:
            q = el + Matrix.Rotation(-f if False else f, 3, "X") @ (q - el) if False else q
    return Vector((q.x * s, q.y, q.z))

def face_shape(p):
    """Older, thinner, meaner."""
    if p.z < 1.42:
        return p
    nose = math.exp(-((p.x / 0.02) ** 2 + ((p.z - 1.535) / 0.026) ** 2)) * smooth(-0.10, -0.135, p.y)
    p = p + Vector((0, -0.017 if KING else -0.007, -0.006 if KING else 0.0)) * nose
    cheek = math.exp(-(((abs(p.x) - 0.052) / 0.02) ** 2 + ((p.z - 1.502) / 0.026) ** 2)) * smooth(-0.03, -0.09, p.y)
    p.x -= math.copysign(0.0075 if KING else 0.004, p.x) * cheek
    p.y += 0.006 * cheek
    brow = math.exp(-(((abs(p.x) - 0.03) / 0.028) ** 2 + ((p.z - 1.598) / 0.011) ** 2)) * smooth(-0.08, -0.12, p.y)
    p.y -= 0.007 * brow; p.z -= 0.004 * brow
    chin = math.exp(-((p.x / 0.04) ** 2 + ((p.z - 1.45) / 0.03) ** 2)) * smooth(-0.05, -0.1, p.y)
    p.y -= 0.004 * chin
    return p
for v in full.data.vertices:
    v.co = arm_pose(face_shape(v.co))
full.data.update()

def bvh(pick):
    bm = bmesh.new(); bm.from_mesh(full.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not pick(f.calc_center_median())], context="FACES")
    t = BVHTree.FromBMesh(bm); bm.free(); return t
HV = [v.co for v in full.data.vertices if 1.60 < v.co.z < 1.64]
HY = (min(v.y for v in HV) + max(v.y for v in HV)) / 2; HR = (max(v.y for v in HV) - min(v.y for v in HV)) / 2; HW = max(v.x for v in HV); TOP = max(v.co.z for v in full.data.vertices)
print("HEAD", HY, HR, HW, TOP)
arm_x = lambda z: 0.185 + max(0, (1.36 - z)) * 0.16
torso = bvh(lambda c: abs(c.x) < (arm_x(c.z) if c.z > .95 else .215) or c.z < 0.5)

def grid(name, rings, close=True, mat="cloth", tint=(1, 1, 1), us=None):
    n = len(rings[0]); vs = [p for r in rings for p in r]; fs = []
    for i in range(len(rings) - 1):
        for k in range(n if close else n - 1):
            fs.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs], [], fs); me.update()
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    uv = me.uv_layers.new(name="UV")
    for li, l in enumerate(me.loops):
        v = l.vertex_index; i, k = divmod(v, n)
        if li % 4 in (1, 2) and k == 0 and close: k = n
        r = rings[i]; girth = sum((r[j] - r[(j + 1) % n]).length for j in range(n)) if close else 1.0
        uv.data[li].uv = (k / n * girth, vs[v].z if hasattr(vs[v], 'z') else 0)
    finish(o, mat, tint); return o

def finish(o, mat, tint, shade=None):
    m = bpy.data.materials.get(mat) or bpy.data.materials.new(mat)
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth = True; p.material_index = 0
    c = o.data.color_attributes.get("Col") or o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, v in enumerate(o.data.vertices):
        t = shade(v.co, v.normal) if shade else tint
        c.data[i].color = (*t, 0.0)

def tube_on(tree, zs, n, off, centre=lambda z: Vector((0, 0.01, z)), reach=0.7, floor=0.0):
    rings = []
    for z in zs:
        c = centre(z); r = []
        for k in range(n):
            a = 2 * math.pi * k / n
            d = Vector((math.sin(a), -math.cos(a), 0))
            h = tree.ray_cast(c + d * reach, -d, reach)
            q = (h[0] - c).length if h[0] else floor
            r.append(q)
        for _ in range(2):
            r = [(r[k - 1] + r[k] * 2 + r[(k + 1) % n]) / 4 for k in range(n)]
        rings.append([c + Vector((math.sin(2 * math.pi * k / n), -math.cos(2 * math.pi * k / n), 0)) * (max(r[k], floor) + (off(z) if callable(off) else off)) for k in range(n)])
    return rings

def steps(a, b, n): return [a + (b - a) * i / (n - 1) for i in range(n)]

def coat(name, top, hem, off, flare, folds, mat, tint, slit=False, n=72, m=54):
    zs = steps(top, hem, m)
    rings = tube_on(torso, zs, n, lambda z: off, floor=0.05)
    waist = 1.02
    for i, z in enumerate(zs):
        if z < waist:
            k = (waist - z) / (waist - hem)
            ref = rings[min(range(m), key=lambda j: abs(zs[j] - 0.93))]
            for j in range(n):
                c = Vector((0, 0.01, z)); d = ref[j] - Vector((0, 0.01, ref[j].z)); u = d.normalized()
                L = max((rings[i][j] - c).length, d.length)
                a = 2 * math.pi * j / n
                w = math.sin(a * folds + noise.noise(Vector((a * 1.5, 0, 3))) * 3) * 0.022 * k ** 0.7
                rings[i][j] = c + u * (L + flare * k + w)
    return grid(name, rings, True, mat, tint)

def drape(o, pin, frames=34, quality=6, coll=None, stiff=8):
    g = o.vertex_groups.new(name="pin")
    for v in o.data.vertices:
        w = pin(v.co)
        if w > 0: g.add([v.index], w, "REPLACE")
    m = o.modifiers.new("cloth", "CLOTH"); s = m.settings
    s.quality = quality; s.mass = 0.35; s.vertex_group_mass = "pin"; s.pin_stiffness = 1.0
    s.tension_stiffness = s.compression_stiffness = 18; s.shear_stiffness = 6; s.bending_stiffness = stiff * 0.06
    m.collision_settings.distance_min = 0.006; m.collision_settings.use_self_collision = False
    m.point_cache.frame_end = frames
    for f in range(1, frames + 1): S.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear(); o.data = me; S.frame_set(1)

# a light body for the cloth to fall on
hull = full.copy(); hull.data = full.data.copy(); S.collection.objects.link(hull)
d = hull.modifiers.new("d", "DECIMATE"); d.ratio = 0.06
dg = bpy.context.evaluated_depsgraph_get(); dg.update()
hull.data = bpy.data.meshes.new_from_object(hull.evaluated_get(dg)); hull.modifiers.clear()
hull.modifiers.new("c", "COLLISION"); hull.collision.thickness_outer = 0.034; hull.hide_render = True
bm = bmesh.new(); bm.from_mesh(hull.data)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.calc_center_median().x) > (arm_x(f.calc_center_median().z) - .01 if f.calc_center_median().z > .95 else .215) and f.calc_center_median().z > .5], context="FACES")
me = bpy.data.meshes.new("trunk"); bm.to_mesh(me); bm.free()
trunk = bpy.data.objects.new("trunk", me); S.collection.objects.link(trunk)
trunk.modifiers.new("c", "COLLISION"); trunk.collision.thickness_outer = 0.012; trunk.hide_render = True; hull.collision.use = False

def shell(name, pick, off, mat, tint, folds=0.0, shade=None, ears=True):
    """Tight clothes: the body's own skin, a little further out."""
    bm = bmesh.new(); bm.from_mesh(full.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not pick(f.calc_center_median())], context="FACES")
    bm.normal_update()
    for v in bm.verts:
        n = v.normal
        w = noise.noise(v.co * 17) * folds + noise.noise(Vector((v.co.x * 9, v.co.y * 9, v.co.z * 38))) * folds
        v.co += n * (off + w)
    if not ears:
        for v in bm.verts:
            if v.co.z > 1.47: v.co.x = max(-HW - off, min(HW + off, v.co.x))
        for _ in range(8): bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    for _ in range(3): bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    uv = me.uv_layers.get("UV") or me.uv_layers.new(name="UV")
    for p in me.polygons:
        n = p.normal
        for li in p.loop_indices:
            c = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (c.x if abs(n.y) >= abs(n.x) else c.y, c.z)
    finish(o, mat, tint, shade); return o

is_arm = lambda c: abs(c.x) > (arm_x(c.z) - 0.02 if c.z > .95 else .215) and c.z > 0.5
wrist = 0.86
def lathe(name, prof, at, mat, tint, n=36, sx=1.0, sy=1.0, tilt=None):
    rings = [[Vector((math.sin(2 * math.pi * k / n) * r * sx, -math.cos(2 * math.pi * k / n) * r * sy, z)) for k in range(n)] for r, z in prof]
    if tilt: rings = [[tilt @ p for p in r] for r in rings]
    return grid(name, [[p + at for p in r] for r in rings], True, mat, tint)

SK = bvh(lambda c: c.z > 1.36)
def strands(name, roots, length, wide, fall, tint, curl=0.2, segs=4, comb=None):
    vs, fs, cs = [], [], []
    for p, n in roots:
        if comb:
            g = comb(p); n = (n * .22 + (g - n * g.dot(n)).normalized()).normalized()
        d = (n + Vector((random.gauss(0, .25), random.gauss(0, .25), random.gauss(0, .2)))).normalized()
        q = p - n * 0.004; L = length(p) * random.uniform(.7, 1.15); side = d.cross(Vector((0, 0, 1)))
        side = (side.normalized() if side.length > .01 else Vector((1, 0, 0))) * wide
        t = random.uniform(.7, 1.3); i0 = len(vs)
        for s in range(segs + 1):
            w = 1 - (s / segs) ** 2
            vs += [q - side * w, q + side * w]; cs += [t, t]
            d = (d + fall + Vector((random.gauss(0, curl), random.gauss(0, curl), random.gauss(0, curl * .4)))).normalized()
            q = q + d * L / segs
            if comb:
                h = SK.find_nearest(q)
                if h[0] and (q - h[0]).dot(h[1]) < .006: q = h[0] + h[1] * random.uniform(.005, .012)
        for s in range(segs): fs.append((i0 + s * 2, i0 + s * 2 + 1, i0 + s * 2 + 3, i0 + s * 2 + 2))
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs], [], fs); me.update()
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    uv = me.uv_layers.new(name="UV")
    for li, l in enumerate(me.loops): uv.data[li].uv = (l.vertex_index % 2 * .02 + l.vertex_index * .013, l.vertex_index // 2 * .05)
    finish(o, "hair", tint)
    for i, t in enumerate(cs): o.data.color_attributes["Col"].data[i].color = (tint[0] * t, tint[1] * t, tint[2] * t, 0)
    return o

def scalp(test, count):
    ps = [p for p in full.data.polygons if p.center.z > 1.38 and test(p.center, p.normal)]
    ws = [p.area for p in ps]
    return [(p.center.copy(), p.normal.copy()) for p in random.choices(ps, ws, k=count)]

def skin(co, n):
    x, y, z = abs(co.x), co.y, co.z
    c = Vector((0.80, 0.62, 0.53) if KING else (0.72, 0.53, 0.43))
    red = math.exp(-((x / .02) ** 2 + ((z - 1.532) / .022) ** 2)) + .7 * math.exp(-(((x - .045) / .02) ** 2 + ((z - 1.525) / .02) ** 2))
    front = smooth(-.05, -.1, y)
    c = c.lerp(Vector((.72, .36, .29)), min(1, red) * .55 * front)
    lips = math.exp(-((x / .026) ** 2 + ((z - 1.492) / .007) ** 2)) * front
    c = c.lerp(Vector((.55, .27, .24)), lips * .7)
    sock = math.exp(-(((x - .033) / .02) ** 2 + ((z - 1.571) / .014) ** 2)) * front
    c = c.lerp(Vector((.40, .24, .21)), sock * .6)
    if not KING:
        jaw = smooth(1.515, 1.48, z) * smooth(1.40, 1.44, z) * smooth(0, -.05, y)
        c = c.lerp(Vector((.36, .29, .26)), jaw * .55)
    c *= .9 + .22 * noise.noise(co * 60) + .16 * noise.noise(co * 14)
    if z < 1.0: c *= .8
    return tuple(max(0, v) for v in c)

keep = lambda c: c.z > (1.36 if KING else 1.40) and abs(c.x) < .11 or (is_arm(c) and c.z < wrist + .03)
flesh = shell("flesh", keep, 0.0, "skin", (1, 1, 1), 0, skin)
for e in eyes:
    c0 = sum((v.co for v in e.data.vertices), Vector()) / len(e.data.vertices)
    def iris(co, n, c0=c0):
        a = math.degrees((co - c0).angle(Vector((0, -1, 0)), 0))
        return (.02, .02, .02) if a < 13 else ((.2, .24, .22) if a < 28 else (.78, .72, .68))
    finish(e, "glaze", (1, 1, 1), iris)
    if not e.data.uv_layers: e.data.uv_layers.new(name="UV")

if KING:
    teal = (.16, .34, .34)
    shell("sleeves", lambda c: is_arm(c) and c.z > wrist, .011, "linen", (.5, .47, .42), .004)
    robe = coat("robe", 1.43, .10, .016, .10, 11, "linen", teal)
    drape(robe, lambda p: 1 if p.z > 1.04 else smooth(.96, 1.04, p.z))
    shell("wide", lambda c: is_arm(c) and c.z > 1.0, .026, "linen", tuple(v * 1.1 for v in teal), .007)
    lathe("belt", [(.0, 1.0), (.012, 1.0), (.015, 1.02), (.012, 1.045), (0, 1.045)], Vector((0, 0, 0)), "leather", (.8, .6, .45)).hide_render = True
    belt = tube_on(torso, steps(1.045, 1.0, 4), 72, .024); grid("belt2", belt, True, "leather", (.9, .7, .5))
    # cloak: open at the front, hung from the shoulders
    n, m = 64, 60; rings = []
    for i, z in enumerate(steps(1.45, .04, m)):
        k = (1.45 - z) / 1.41; r = []
        for j in range(n):
            a = math.radians(48 + (264) * j / (n - 1))
            d = Vector((math.sin(a), -math.cos(a), 0)); sh = smooth(0, .11, k)
            rad = (.10 + .15 * sh + .13 * k) * (1.0 if abs(d.x) < .5 else 1.0)
            wx = 1 + .30 * sh * (1 - k * .5)
            r.append(Vector((d.x * rad * wx, d.y * rad * (.82 + .3 * k) + .03 + math.sin(j * .62) * .018 * k, z)))
        rings.append(r)
    hull.collision.use = True; trunk.collision.use = False
    cloak = grid("cloak", rings, False, "cloth", (.62, .55, .62))
    drape(cloak, lambda p: 1 if p.z > 1.40 else 0, frames=46, stiff=3)
    cloak.modifiers.new("s", "SOLIDIFY").thickness = .008
    fur = []
    for i in range(5200):
        a = math.radians(random.uniform(30, 330)); t = random.uniform(0, math.tau)
        d = Vector((math.sin(a), -math.cos(a), 0)); c = Vector((d.x * .155, d.y * .115 + .012, 1.415 - .025 * abs(d.x) - (.05 if d.y < -.4 else 0)))
        q = d * math.cos(t) + Vector((0, 0, 1)) * math.sin(t); fur.append((c + q * .036, q))
    strands("fur", fur, lambda p: .045, .0022, Vector((0, 0, -.18)), (.34, .27, .21), .25, 3)
    beard = scalp(lambda c, n: c.y < -.035 and c.z < 1.512 + abs(c.x) * .55 and c.z > 1.425 and not (abs(c.x) < .024 and 1.478 < c.z < 1.499) and n.y < .3, 5200)
    strands("beard", beard, lambda p: .035 + .10 * smooth(1.50, 1.44, p.z) * smooth(.06, 0, abs(p.x)), .0009, Vector((0, .02, -.6)), (.40, .34, .29), .22, 5)
    hair = scalp(lambda c, n: (c.z > 1.665 - .9 * (c.y - HY + HR * .62) or c.y > HY + .02) and c.z > 1.50 and not (abs(c.x) > .068 and c.y < .03 and c.z < 1.6), 9000)
    strands("hair", hair, lambda p: .17 + .05 * random.random(), .0009, Vector((0, .02, -.55)), (.34, .28, .23), .05, 7, comb=lambda p: Vector((math.copysign(.5, p.x) * smooth(0, .03, abs(p.x)), .9, -.1 - 2.5 * smooth(1.68, 1.58, p.z))))
    strands("brows", scalp(lambda c, n: c.y < -.09 and 1.588 < c.z < 1.602 and .012 < abs(c.x) < .052, 420), lambda p: .017, .0008, Vector((0, 0, .02)), (.3, .25, .21), .3, 2)
    tl = Matrix.Rotation(math.radians(-9), 3, "Y") @ Matrix.Rotation(math.radians(5), 3, "X")
    at = Vector((.004, HY + .004, TOP - .062)); R = .104
    lathe("crown", [(R, 0), (R + .005, .004), (R + .005, .028), (R, .032), (R - .004, .03), (R - .004, 0)], at, "gold", (1, 1, 1), 48, .88, 1.08, tl)
    for k in range(8):
        a = math.tau * k / 8; d = Vector((math.sin(a) * .88, -math.cos(a) * 1.08, 0)); s = Vector((math.cos(a) * .88, math.sin(a) * 1.08, 0))
        h = .055 if k % 2 == 0 else .035
        pts = [(-.02, .028), (.02, .028), (.011, .04), (.015, h), (0, h + .014), (-.015, h), (-.011, .04)]
        me = bpy.data.meshes.new("p"); ring = [at + tl @ (d * (R + .003) + s * u + Vector((0, 0, v)) + d * v * .12) for u, v in pts]
        back = [p - (tl @ d) * .006 for p in ring]; L = len(pts)
        me.from_pydata([tuple(p) for p in ring + back], [], [tuple(range(L)), tuple(range(2 * L - 1, L - 1, -1))] + [(i, L + i, L + (i + 1) % L, (i + 1) % L) for i in range(L)])
        o = bpy.data.objects.new("point", me); S.collection.objects.link(o); me.uv_layers.new(name="UV"); finish(o, "gold", (1, 1, 1))
        for p in me.polygons: p.use_smooth = False
        g = lathe("gem", [(0, -.007), (.006, -.003), (.006, .003), (0, .007)], at + tl @ (d * (R + .007) + Vector((0, 0, .016))), "gem", (.55, .02, .04) if k % 2 == 0 else (.03, .12, .4), 10)
else:
    shell("mail", lambda c: (is_arm(c) and c.z > wrist), .013, "mail", (.62, .62, .64), .003)
    hau = 0 and coat("hauberk", 1.44, .60, .012, .03, 9, "steel", (.62, .62, .64))
    hau and drape(hau, lambda p: 1 if p.z > 1.0 else smooth(.9, 1.0, p.z), frames=24)
    sur = coat("surcoat", 1.42, .50, .024, .085, 10, "cloth", (1, 1, 1))
    drape(sur, lambda p: 1 if p.z > 1.04 else smooth(.96, 1.04, p.z))
    grid("belt", tube_on(torso, steps(1.05, 1.005, 4), 72, .036), True, "leather", (.9, .7, .5))
    shell("hose", lambda c: c.z < .95 and abs(c.x) < .3 and not is_arm(c) and c.z > .1, .008, "linen", (.36, .31, .26), .004)
    shell("boots", lambda c: c.z < .36, .013, "leather", (.6, .48, .38), .003)
    shell("gloves", lambda c: is_arm(c) and c.z < wrist + .05, .005, "leather", (.8, .62, .46), .001)
    # mail coif round the face, and a nasal helm
    face = lambda c: ((c.x / .056) ** 2 + ((c.z - 1.535) / .072) ** 2) < 1 and c.y < -.04
    shell("coif", lambda c: c.z > 1.36 and abs(c.x) < .2 and not face(c), .014, "mail", (.62, .62, .64), .002, ears=False)
    lathe("cape", [(.078, 1.47), (.10, 1.445), (.15, 1.415), (.188, 1.38), (.212, 1.33), (.222, 1.28)], Vector((0, .01, 0)), "mail", (.62, .62, .64), 48, 1.06, .74)
    C = Vector((0, HY, 0)); w, d = HW + .024, HR + .026; T = TOP + .028
    lathe("helm", [(1, 1.592), (1.0, 1.615), (.96, 1.645), (.86, T - .05), (.62, T - .018), (.3, T + .006), (0, T + .016)], C, "steel", (1, 1, 1), 48, w, d)
    lathe("rim", [(1, 1.586), (1.045, 1.588), (1.045, 1.609), (1, 1.611)], C, "bronze", (1, 1, 1), 48, w, d)
    for a in range(12):
        t = math.tau * a / 12; lathe("rivet", [(0, -.004), (.0045, -.002), (.0045, .002), (0, .004)], C + Vector((math.sin(t) * w * 1.05, -math.cos(t) * d * 1.05, 1.5985)), "steel", (1, 1, 1), 8)
    y0 = HY - d * 1.045; yn = min(v.co.y for v in full.data.vertices if 1.52 < v.co.z < 1.55) - .008; q = [(-.010, y0, 1.60), (.010, y0, 1.60), (.015, yn, 1.528), (-.015, yn, 1.528)]
    me = bpy.data.meshes.new("nasal")
    me.from_pydata(q + [(x, y + .004, z) for x, y, z in q], [], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    o = bpy.data.objects.new("nasal", me); S.collection.objects.link(o); me.uv_layers.new(name="UV"); finish(o, "steel", (1, 1, 1))
    for f in me.polygons: f.use_smooth = False
    hand = min((p.center for p in full.data.polygons if p.center.x < -.2 and p.center.z < .85), key=lambda c: c.z) + Vector((0, 0, .09))
    lathe("spear", [(.0, 0), (.015, 0), (.0145, 2.05), (0, 2.05)], Vector((hand.x, hand.y - .02, 0)), "wood", (1, 1, 1), 10)
    lathe("head", [(.017, 2.0), (.018, 2.06), (.034, 2.10), (.018, 2.24), (0, 2.31)], Vector((hand.x, hand.y - .02, 0)), "steel", (1, 1, 1), 4)

for n in {full.name, hull.name, trunk.name} | {o.name for o in S.objects if o.hide_render}:
    bpy.data.objects.remove(bpy.data.objects[n])
for o in list(S.objects):
    if len(o.data.polygons) > 9000:
        d = o.modifiers.new("d", "DECIMATE"); d.ratio = 9000 / len(o.data.polygons) if o.name != "flesh" else .5
COL = {"skin": (1, 1, 1), "hair": (.5, .47, .43), "glaze": (1, 1, 1), "linen": (.35, .32, .28), "cloth": (.25, .02, .03), "leather": (.09, .05, .03), "gold": (.8, .5, .15), "gem": (1, 1, 1), "steel": (.32, .33, .35), "mail": (.3, .31, .33), "bronze": (.3, .22, .1), "wood": (.2, .13, .08)}
for m in bpy.data.materials:
    m.use_nodes = True; nt = m.node_tree; p = nt.nodes["Principled BSDF"]; p.inputs["Roughness"].default_value = .4 if m.name in ("steel", "gold", "gem", "glaze") else .7
    p.inputs["Metallic"].default_value = 1 if m.name in ("steel", "gold", "bronze") else 0
    at = nt.nodes.new("ShaderNodeVertexColor"); at.layer_name = "Col"; mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1
    mx.inputs[7].default_value = (*COL.get(m.name, (.5, .5, .5)), 1); nt.links.new(at.outputs[0], mx.inputs[6]); nt.links.new(mx.outputs[2], p.inputs["Base Color"])
print("PARTS", [(o.name, len(o.data.polygons)) for o in S.objects])
S.render.engine = "CYCLES"; S.cycles.samples = 20; S.cycles.use_denoising = False
w = bpy.data.worlds.new("w"); S.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.16, .19, .25, 1)
for e, r in ((4.0, (.95, 0, -.8)), (1.5, (1.2, 0, 2.4))):
    l = bpy.data.lights.new("l", "SUN"); l.energy = e; l.angle = .1; lo = bpy.data.objects.new("l", l); lo.rotation_euler = r; S.collection.objects.link(lo)
c = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", c); S.collection.objects.link(co); S.camera = co; c.type = "ORTHO"
S.render.resolution_x, S.render.resolution_y = 460, 640
for i, (sc, z, az) in enumerate([(2.45 if not KING else 2.0, 1.12 if not KING else .92, .45), (.52, 1.56, .5)]):
    c.ortho_scale = sc; co.location = (4 * math.sin(az), -4 * math.cos(az), z); co.rotation_euler = (math.pi / 2, 0, az)
    S.render.filepath = preview.replace(".png", f"{i}.png"); bpy.ops.render.render(write_still=True)
for o in list(S.objects):
    if o.type != "MESH": bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True)

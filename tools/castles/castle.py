# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Building blocks for 2.0 castles (docs/LEVEL_FORMAT.md, format 2).

A castle is a Python file that lays courses of stone, spans floors, hangs
bells and seats royals, then writes game/data/castles/<id>.json. Metres, y up.
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def r(v):
    return round(float(v), 4)


def outline(p):
    """Corners of a part, or of the box round it, in castle metres."""
    x, y = p["pos"]
    a = math.radians(p.get("rot", 0))
    w, h = p.get("size", (2 * p.get("radius", 0), 2 * p.get("radius", 0)))
    kind = p.get("shape", "rect")
    if kind == "poly":
        q = p["points"]
    elif kind == "tri":
        q = [(0, h / 2), (w / 2, -h / 2), (-w / 2, -h / 2)]
    elif kind == "circle":
        q = [(p["radius"] * math.cos(t * math.pi / 8), p["radius"] * math.sin(t * math.pi / 8)) for t in range(16)]
    else:
        q = [(-w / 2, h / 2), (w / 2, h / 2), (w / 2, -h / 2), (-w / 2, -h / 2)]
    return [(x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a)) for u, v in q]


def overlap(p, q):
    """How deep two convex outlines are in each other, 0 when they are not."""
    deep = 9.0
    for poly in (p, q):
        for i, (x0, y0) in enumerate(poly):
            x1, y1 = poly[(i + 1) % len(poly)]
            n = math.hypot(x1 - x0, y1 - y0)
            if n < 1e-6:
                continue
            nx, ny = (y1 - y0) / n, (x0 - x1) / n
            a, b = [u * nx + v * ny for u, v in p], [u * nx + v * ny for u, v in q]
            deep = min(deep, max(a) - min(b), max(b) - min(a))
            if deep <= 0:
                return 0.0
    return deep


class Castle:
    def __init__(self, cid, seed=1):
        self.id = cid
        self.rng = random.Random(seed)
        self.d = {
            "$schema": "../schemas/castle.schema.json", "format": 2, "id": cid, "parts": [], "links": [], "actors": [],
            "rooms": [], "dressing": [], "water": [],
        }

    # ------------------------------------------------------------ parts ---
    def part(self, x, y, w=1.0, h=1.0, mat="stone", **kw):
        """A part centred on (x, y)."""
        p = {"material": mat, "pos": [r(x), r(y)], "size": [r(w), r(h)]}
        p.update(kw)
        self.d["parts"].append(p)
        return p

    def on(self, x, y, w=1.0, h=1.0, mat="stone", **kw):
        """A part standing on height y."""
        return self.part(x, y + h / 2, w, h, mat, **kw)

    def poly(self, x, y, pts, mat="stone", **kw):
        p = {"shape": "poly", "material": mat, "pos": [r(x), r(y)],
             "points": [[r(a), r(b)] for a, b in pts]}
        xs, ys = [a for a, _ in pts], [b for _, b in pts]
        p["size"] = [r(max(xs) - min(xs)), r(max(ys) - min(ys))]
        p.update(kw)
        self.d["parts"].append(p)
        return p

    def wall(self, x, y, w, h, course=1.0, mat="stone", split=False, **kw):
        """Courses of masonry from y up. `split` halves every other course."""
        n = max(1, round(h / course))
        ch = h / n
        for i in range(n):
            if split and i % 2:
                self.on(x - w / 4, y + i * ch, w / 2, ch, mat, **kw)
                self.on(x + w / 4, y + i * ch, w / 2, ch, mat, **kw)
            else:
                self.on(x, y + i * ch, w, ch, mat, **kw)
        return y + h

    def storey(self, xs, y, h, t=0.8, course=0.9, mat="stone", wall=None, slab=None, over=0.5, thick=0.32,
               floor="wood", ids=None):
        """Walls at `xs` and a floor across them, in one piece or (with a list
        of `ids`) one to a bay. Returns the height one stands on upstairs."""
        for x in xs:
            self.wall(x, y, t, h, course, mat, **(wall or {}))
        slab = {"style": "floor" if floor == "wood" else "cornice", **(slab or {})}
        if isinstance(ids, (list, tuple)):
            for i, n in enumerate(ids):
                a = xs[i] - (t / 2 + over if i == 0 else 0)
                b = xs[i + 1] + (t / 2 + over if i == len(ids) - 1 else 0)
                self.on((a + b) / 2, y + h, b - a - 0.01, thick, floor, id=n, **slab)
        else:
            a, b = xs[0] - t / 2 - over, xs[-1] + t / 2 + over
            self.on((a + b) / 2, y + h, b - a, thick, floor, **({"id": ids} if ids else {}), **slab)
        return y + h + thick

    def ledged(self, xs, y, h, t=0.7, lip=0.3, corbel=0.35, course=0.9, mat="stone", thick=0.24, floor="wood",
               ids=None, wall=None, ledge=None, slab=None):
        """Walls that go on up, with a ledge at `y + h` for the floors to lie
        on, so that a floor can go and leave the walls standing. Returns the
        foot of the next storey's walls; one stands `thick` above that."""
        wall = wall or {}
        for x in xs:
            self.wall(x, y, t, h - corbel, course, mat, **wall)
            self.on(x, y + h - corbel, t + 2 * lip, corbel, mat, **{**wall, "style": "corbel", **(ledge or {})})
        slab = {"style": "floor" if floor == "wood" else "cornice", **(slab or {})}
        for i in range(len(xs) - 1):
            w = xs[i + 1] - xs[i] - t - 0.03
            self.on((xs[i] + xs[i + 1]) / 2, y + h, w, thick, floor, **({"id": ids[i]} if ids else {}), **slab)
        return y + h

    def merlons(self, x0, x1, y, w=0.55, h=0.75, gap=0.5, mat="stone", **kw):
        n = max(2, int((x1 - x0 + gap) // (w + gap)))
        step = (x1 - x0 - w) / (n - 1)
        for i in range(n):
            self.on(x0 + w / 2 + i * step, y, w, h, mat, style="merlon", **kw)

    def roof(self, x, y, w, h, mat="slate", **kw):
        kw.setdefault("style", "spire")
        return self.on(x, y, w, h, mat, shape="tri", **kw)

    def lean(self, since, pivot, deg):
        """Tilt every part and room added after `since` = c.mark() about a point."""
        a = math.radians(deg)
        turn = lambda x, y: [r(pivot[0] + (x - pivot[0]) * math.cos(a) - (y - pivot[1]) * math.sin(a)),
                             r(pivot[1] + (x - pivot[0]) * math.sin(a) + (y - pivot[1]) * math.cos(a))]
        for p in self.d["parts"][since[0]:]:
            p["pos"] = turn(*p["pos"])
            p["rot"] = r(p.get("rot", 0) + deg)
        for m in self.d["rooms"][since[1]:]:
            m["lean"] = [pivot[0], pivot[1], deg]
        return turn

    def balance(self, since):
        """(x, y, tonnes) of the centre of mass of the parts after `since`."""
        mats = json.loads((ROOT / "game/data/materials.json").read_text())["materials"]
        m = mx = my = 0.0
        for p in self.d["parts"][since[0]:]:
            q = outline(p)
            area = abs(sum(q[i][0] * q[(i + 1) % len(q)][1] - q[(i + 1) % len(q)][0] * q[i][1] for i in range(len(q)))) / 2
            w = area * mats[p["material"]]["density"] * p.get("heavy", 1)
            cx, cy = sum(a for a, _ in q) / len(q), sum(b for _, b in q) / len(q)
            m, mx, my = m + w, mx + w * cx, my + w * cy
        return round(mx / m, 3), round(my / m, 3), round(m / 1000, 1)

    def mark(self):
        return len(self.d["parts"]), len(self.d["rooms"])

    # ------------------------------------------------------------ others ---
    def link(self, kind, b, at_a, at_b=None, a=None, **kw):
        k = {"type": kind, "b": b, "at_a": [r(v) for v in at_a]}
        if at_b:
            k["at_b"] = [r(v) for v in at_b]
        if a:
            k["a"] = a
        k.update(kw)
        self.d["links"].append(k)

    def actor(self, name, kind, x=0, y=0, **kw):
        a = {"name": name, "kind": kind, "pos": [r(x), r(y)]}
        a.update(kw)
        self.d["actors"].append(a)

    def room(self, x0, y0, x1, y1, look="hall", on=None, **kw):
        """Back wall and furnishings nobody can bump into. `on` is the part
        that carries it: when that goes, the wall goes."""
        m = {"rect": [r(x0), r(y0), r(x1), r(y1)], "look": look}
        if on:
            m["on"] = on
        m.update(kw)
        self.d["rooms"].append(m)

    def dress(self, what, x, y=None, z=0.0, **kw):
        m = {"what": what, "x": r(x), "z": r(z)}
        if y is not None:
            m["y"] = r(y)
        m.update(kw)
        self.d["dressing"].append(m)

    def check(self, slack=0.012):
        """Things that start inside each other push each other over."""
        solid = [(p, outline(p)) for p in self.d["parts"] if not p.get("aloof")]
        joined = {frozenset((k.get("a"), k["b"])) for k in self.d["links"] if k["type"] == "hinge"}
        for a in self.d["actors"]:
            x, y = (a.get("hideouts") or [a])[0]["pos"]
            solid.append(({"id": a["name"], "pos": [x, y]}, outline(
                {"pos": [x, y + a.get("height", 1.6) / 2], "size": [a.get("width", 0.62), a.get("height", 1.6)]})))
        # Limbs grow out of each other, and out of a trunk.
        grown = lambda p: p.get("tag") in ("limb", "twig", "trunk") or any("limb" in t for t in tags(p))
        named = {p["id"]: p for p in self.d["parts"] if "id" in p}
        tags = lambda p: [named[n].get("tag", "") for n in p.get("held", []) if n in named]
        bad = 0
        for i, (p, pp) in enumerate(solid):
            for q, qq in solid[:i]:
                if frozenset((p.get("id"), q.get("id"))) in joined:
                    continue
                if grown(p) and grown(q):
                    continue
                deep = overlap(pp, qq)
                if deep > slack:
                    bad += 1
                    print(f"  overlap {deep:.3f} m: {q.get('id') or q.get('style')} {q['pos']} / "
                          f"{p.get('id') or p.get('style')} {p['pos']}")
        return bad

    def close_up(self):
        """Back walls reach the ceiling: nobody wants to see the sky over one."""
        for m in self.d["rooms"]:
            if "lean" in m:
                continue
            x0, y0, x1, y1 = m["rect"]
            over = [p["pos"][1] - p["size"][1] / 2 for p in self.d["parts"]
                    if "size" in p and p.get("shape", "rect") == "rect" and abs(p.get("rot", 0)) < 2
                    and min(p["pos"][0] + p["size"][0] / 2, x1) - max(p["pos"][0] - p["size"][0] / 2, x0)
                    > 0.6 * (x1 - x0)]
            gap = min((y - y1 for y in over if y > y1 - 0.02), default=0)
            if 0.03 < gap < 0.4:
                m["rect"][3] = r(y1 + gap)

    def write(self):
        self.close_up()
        out = ROOT / "game/data/castles" / f"{self.id}.json"
        old = json.loads(out.read_text()) if out.exists() else {}
        # Par is measured by the validator's human mode, not written here.
        if "par" in old and "par" not in self.d:
            self.d["par"] = old["par"]
        text = "{\n"
        items = list(self.d.items())
        for i, (k, v) in enumerate(items):
            end = "," if i < len(items) - 1 else ""
            if isinstance(v, list) and v and isinstance(v[0], (dict, list)):
                rows = ",\n".join("    " + json.dumps(e, ensure_ascii=False) for e in v)
                text += f"  {json.dumps(k)}: [\n{rows}\n  ]{end}\n"
            else:
                text += f"  {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}{end}\n"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(text + "}\n")
        dyn = [p for p in self.d["parts"] if not p.get("static")]
        print(f"{self.id}: {len(self.d['parts'])} parts ({len(dyn)} loose), "
              f"{len(self.d['links'])} links, {len(self.d['actors'])} actors")
        self.check()

# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Building blocks for 2.0 castles (docs/LEVEL_FORMAT.md, format 2).

A castle is a Python file that lays courses of stone, spans floors, hangs
bells and seats royals, then writes game/data/castles/<id>.json. Metres, y up.
"""
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def r(v):
    return round(float(v), 4)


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

    def merlons(self, x0, x1, y, w=0.55, h=0.75, gap=0.5, mat="stone", **kw):
        n = max(2, int((x1 - x0 + gap) // (w + gap)))
        step = (x1 - x0 - w) / (n - 1)
        for i in range(n):
            self.on(x0 + w / 2 + i * step, y, w, h, mat, style="merlon", **kw)

    def roof(self, x, y, w, h, mat="slate", **kw):
        kw.setdefault("style", "spire")
        return self.on(x, y, w, h, mat, shape="tri", **kw)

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

    def write(self):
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

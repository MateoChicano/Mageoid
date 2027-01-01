#!/usr/bin/env python3
"""Genere un blockout jouable (.tscn) par salle de la carte Mageoid.

Les liaisons, portes et objets viennent de `generate_map_layout.py` ; la forme
de chaque salle vient de `rooms_blockout.txt`.

    python3 tools/generate_rooms.py --check      verifie les layouts, n'ecrit rien
    python3 tools/generate_rooms.py              cree les salles manquantes
    python3 tools/generate_rooms.py --force      reecrit TOUTES les salles
    python3 tools/generate_rooms.py --force c_hall m_puits    ... seulement celles-ci
    python3 tools/generate_rooms.py --preview    planches d'apercu dans docs/blockout/

Sans --force, une salle existante n'est jamais touchee : les retouches faites
dans l'editeur Godot sont conservees.
"""
from __future__ import annotations

import os
import re
import sys
import unicodedata
from collections import deque
from multiprocessing import Pool

from generate_map_layout import ABILITIES, EDGES, ROOMS, ZONES

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
LEVELS = os.path.join(ROOT, "Mageoid", "levels")
T = 32          # taille d'une case
WALL = 4        # epaisseur des murs lateraux
FLOOR = 3       # epaisseur du sol
JUMP = 4        # hauteur de saut prudente (reelle : ~5 cases sans High Jump)

FOLDERS = {
    "cristalle": "Cristallerie", "marais": "Marais", "fournaise": "Fournaise",
    "abysses": "Abysses", "cathedrale": "Cathedrale", "necropole": "Necropole",
    "noyau": "Noyau", "nexus": "Nexus",
}
# Indices de PlayerAbilities.Ability
ENUM = {"MB": 7, "BM": 8, "CB": 9, "MS": 10, "SM": 11, "IC": 12, "SP": 13,
        "PL": 14, "WV": 15, "HJ": 17, "SB": 18, "SA": 19, "SJ": 20, "BO": 21,
        "VS": 22, "GS": 23, "GR": 24, "XR": 25, "PB": 26}
INFO = {r[0]: r for r in ROOMS}


def slug(name):
    name = name.replace("œ", "oe").replace("Œ", "Oe")
    name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode()
    return re.sub(r"[^A-Za-z0-9]+", "_", name).strip("_")


def res_path(rid):
    return f"res://levels/{FOLDERS[INFO[rid][1]]}/{slug(INFO[rid][4])}.tscn"


def gate_codes(gate):
    """Capacites exigees ; les reserves (ET) ne sont pas des capacites."""
    codes = []
    for part in gate.split("+"):
        if part == "5 TIRS":
            codes += ["CB", "IC", "SP", "PL", "WV"]
        elif part in ENUM:
            codes.append(part)
    return codes


class Door:
    def __init__(self, to, side, pos, gate):
        self.to, self.side, self.pos, self.gate = to, side, pos, gate


class Room:
    def __init__(self, rid, iw, ih, tokens):
        self.id, self.iw, self.ih, self.tokens = rid, iw, ih, tokens
        self.name, self.zone, self.item, self.kind = (
            INFO[rid][4], INFO[rid][1], INFO[rid][5], INFO[rid][6])
        pos = {t[1]: int(t[2]) for t in tokens if t[0] == "D"}
        self.doors = []
        seen = set()
        for a, b, gate in EDGES:
            if rid not in (a, b):
                continue
            to = b if a == rid else a
            if to in seen:
                continue
            seen.add(to)
            dx, dy = INFO[to][2] - INFO[rid][2], INFO[to][3] - INFO[rid][3]
            side = "R" if dx > 0 else "L" if dx < 0 else "D" if dy > 0 else "U"
            # Une seule porte par liaison : cote depart, ou salle du bas si vertical.
            mine = (side == "U") if side in "UD" else (a == rid)
            if to not in pos:
                raise SystemExit(f"{rid} : position de porte manquante vers {to}")
            self.doors.append(Door(to, side, pos.pop(to), gate if mine else ""))
        if pos:
            raise SystemExit(f"{rid} : porte(s) absente(s) de la carte : {list(pos)}")
        self.ceil = 5 if any(d.side == "U" and d.gate for d in self.doors) else 3
        self.w, self.h = iw + 2 * WALL, ih + self.ceil + FLOOR
        self.solids, self.thins, self.decor, self.fluids = [], [], [], []
        self.things, self.notes, self.start = [], [], None
        self._parse()
        self._grid()

    def _parse(self):
        # rectangles en cases interieures : (nom, x, e_bas, w, h)
        for t in self.tokens:
            k = t[0]
            if k == "N":
                self.notes.append((int(t[1]), int(t[2]), " ".join(t[3:])))
                continue
            if k == "D":
                continue
            n = [int(v) for v in t[1:]]
            if k == "B":
                self.solids.append(("Bloc", n[0], 0, n[1], n[2]))
            elif k == "P":
                self.solids.append(("Plateforme", n[0], n[2] - 1, n[1], 1))
            elif k == "C":
                self.solids.append(("Plafond", n[0], self.ih - n[2], n[1], n[2]))
            elif k == "V":
                self.solids.append(("Bloc", n[0], n[2], n[1], n[3]))
            elif k == "T":
                self.thins.append((n[0], n[1], n[2]))
            elif k == "Z":
                for i, e in enumerate(range(n[2], n[3] + 1, 3)):
                    self.thins.append((n[0] + (n[4] if i % 2 else 0), n[1], e))
            elif k == "F":
                self.decor.append((n[0], n[2], n[1], n[3]))
            elif k in "WL":
                self.fluids.append((k, *n))
            elif k == "Q":
                self.start = tuple(n)
            elif k in "ISGXA":
                self.things.append((k, *n))
            else:
                raise SystemExit(f"{self.id} : commande inconnue {t}")
        for d in self.doors:
            if d.side == "U":
                e = self.ih - (3 if d.gate else 4)
                if not any(e == t[2] and t[0] <= d.pos and t[0] + t[1] >= d.pos + 3
                           for t in self.thins):
                    self.thins.append((d.pos - 1, 5, e))
            elif d.side in "LR" and d.pos > 0:
                x = 0 if d.side == "L" else self.iw - 3
                if not any(s[2] + s[4] == d.pos and s[1] <= x and s[1] + s[3] >= x + 3
                           for s in self.solids):
                    self.solids.append(("Plateforme", x, d.pos - 1, 3, 1))

    def _grid(self):
        self.solid = {(x, e) for _, x0, e0, w, h in self.solids
                      for x in range(x0, x0 + w) for e in range(e0, e0 + h)}
        self.thin = {(x, e) for x0, w, e in self.thins for x in range(x0, x0 + w)}

    # --- verification ------------------------------------------------------
    def free(self, x, e):
        return 0 <= x < self.iw and 0 <= e < self.ih and (x, e) not in self.solid

    def body(self, x, e):
        return self.free(x, e) and self.free(x, e + 1)

    def ground(self, x, e):
        return e == 0 or (x, e - 1) in self.solid or (x, e) in self.thin

    def anchors(self):
        """Cases debout correspondant a chaque porte / objet."""
        out = {}
        for d in self.doors:
            if d.side == "L":
                out[d.to] = (0, d.pos)
            elif d.side == "R":
                out[d.to] = (self.iw - 1, d.pos)
            elif d.side == "D":
                out[d.to] = (d.pos + 1, 0)
            else:
                out[d.to] = (d.pos + 1, self.ih - (3 if d.gate else 4))
        for i, t in enumerate(self.things):
            if t[0] in "ISGX":
                out[f"{t[0]}{i}"] = (t[1], t[2])
        if self.start:
            out["depart"] = self.start
        return out

    def reach(self, start, stop=()):
        """Cases debout atteignables a pied + saut simple (sans saut mural).

        S'arrete des qu'une case de `stop` est atteinte."""
        q, seen, stood = deque([(*start, "g", 0)]), set(), set()
        while q:
            s = q.popleft()
            if s in seen:
                continue
            seen.add(s)
            x, e, m, n = s
            if m == "g":
                stood.add((x, e))
                if (x, e) in stop:
                    break
                for nx in (x - 1, x + 1):
                    if self.free(nx, e):        # accroupi / morph en tunnel
                        q.append((nx, e, "g" if self.ground(nx, e) else "f", 0))
                if self.body(x, e):
                    q.append((x, e, "u", 0))
            elif m == "u":
                if n < JUMP and self.body(x, e + 1):
                    for nx in (x - 1, x, x + 1):
                        if self.body(nx, e + 1):
                            q.append((nx, e + 1, "u", n + 1))
                q.append((x, e, "a", 0))
            elif m == "a":
                if n < 1:
                    for nx in (x - 1, x + 1):
                        if self.body(nx, e):
                            q.append((nx, e, "a", n + 1))
                q.append((x, e, "f", 0))
            else:
                if self.ground(x, e):
                    q.append((x, e, "g", 0))
                elif self.free(x, e - 1):
                    steps = (x - 1, x, x + 1) if n < 5 or n % 3 == 0 else (x,)
                    for nx in steps:
                        if self.body(nx, e) and self.free(nx, e - 1):
                            q.append((nx, e - 1, "f", n + 1))
        return stood

    def check(self):
        errs = []
        if self.iw < 16 or self.ih < 9:
            errs.append("salle plus petite que l'ecran")
        for _, x, e, w, h in self.solids:
            if x < 0 or x + w > self.iw or e < 0 or e + h > self.ih:
                errs.append(f"bloc hors salle {x, e, w, h}")
        for x, w, e in self.thins:
            if x < 0 or x + w > self.iw or e >= self.ih:
                errs.append(f"plateforme hors salle {x, w, e}")
            if any((c, e) in self.solid for c in range(x, x + w)):
                errs.append(f"plateforme {x, w, e} noyee dans un bloc")
        for x, e, w, h in self.decor + [(f[1], 0, f[2], f[3]) for f in self.fluids]:
            if min(w, h) < 1 or x < 0 or x + w > self.iw or e < 0 or e + h > self.ih:
                errs.append(f"decor hors salle {x, e, w, h}")
        for d in self.doors:
            if d.side in "LR":
                xs = range(3) if d.side == "L" else range(self.iw - 3, self.iw)
                cells = [(x, e) for x in xs for e in range(d.pos, d.pos + 3)]
            elif d.side == "D":
                cells = [(x, e) for x in range(d.pos, d.pos + 3) for e in range(3)]
            else:
                e0 = self.ih - (3 if d.gate else 4)
                cells = [(x, e) for x in range(d.pos, d.pos + 3) for e in range(e0, self.ih)]
            bad = [c for c in cells if not self.free(*c)]
            if bad:
                errs.append(f"porte vers {d.to} obstruee {bad[:3]}")
        pts = self.anchors()
        for name, p in pts.items():
            if not self.body(*p) or not self.ground(*p):
                errs.append(f"{name} mal place {p}")
        if errs:
            return errs
        doors = {d.to for d in self.doors}
        for name in doors | ({"depart"} & set(pts)):
            got = self.reach(pts[name])
            miss = [k for k, p in pts.items() if p not in got]
            if miss:
                errs.append(f"depuis {name} : inaccessible {miss}")
        allreach = self.reach(next(pts[d] for d in pts if d in doors))
        lost = [t for t in self.thins if not any((x, t[2]) in allreach
                for x in range(t[0], t[0] + t[1]))]
        lost += [s[1:] for s in self.solids if s[0] == "Plateforme" and not any(
            (x, s[2] + 1) in allreach for x in range(s[1], s[1] + s[3]))]
        if lost:
            errs.append(f"plateformes inaccessibles {lost}")
        # aucune case atteignable ne doit etre un cul-de-sac
        safe = {pts[self.doors[0].to]}
        for p in sorted(allreach):
            if self.body(*p) and p[1] == 0:
                if not self.reach(p, safe) & safe:
                    errs.append(f"piege en {p}")
                    break
                safe.add(p)
        return errs

    def start_cell(self):
        if self.start:
            return self.start
        d = next((d for d in self.doors if d.side in "LR"), None)
        if d:
            return (1 if d.side == "L" else self.iw - 2, d.pos)
        d = self.doors[0]
        return self.anchors()[d.to]

    # --- pixels ------------------------------------------------------------
    def px(self, x, e):
        """Coin (x, e) en pixels : e = 0 est le dessus du sol, a y = 0."""
        return x * T, -e * T

    def rect(self, x, e, w, h):
        """Centre et taille en pixels d'un rectangle (x, e_bas, w, h)."""
        return (x + w / 2) * T, -(e + h / 2) * T, w * T, h * T


def load_rooms():
    rooms, cur = {}, None
    with open(os.path.join(HERE, "rooms_blockout.txt"), encoding="utf-8") as f:
        raw = []
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("@"):
                rid, w, h = line[1:].split()
                cur = (rid, int(w), int(h), [])
                raw.append(cur)
            else:
                cur[3].extend(t.split() for t in line.split(";") if t.strip())
    for rid, w, h, toks in raw:
        rooms[rid] = Room(rid, w, h, toks)
    missing = set(INFO) - set(rooms)
    if missing:
        raise SystemExit(f"Salles sans layout : {sorted(missing)}")
    return rooms


def check_world(rooms):
    """Parcours complet : portes + objets, depuis Atterrissage."""
    gates = {frozenset((r.id, d.to)): d.gate for r in rooms.values()
             for d in r.doors if d.gate}
    have, seen, order = set(), {"c_land"}, []
    grew = True
    while grew:
        grew = False
        for rid in list(seen):
            it = rooms[rid].item
            if it and (rid, it) not in order:
                order.append((rid, it))
                have.add(it)
                grew = True
            for d in rooms[rid].doors:
                g = gates.get(frozenset((rid, d.to)), "")
                if d.to not in seen and all(c in have for c in gate_codes(g)):
                    seen.add(d.to)
                    grew = True
    return sorted(set(rooms) - seen), order


# ---------------------------------------------------------------------------
# Ecriture .tscn
# ---------------------------------------------------------------------------

def rgb(hex_color, k=1.0, a=1.0):
    v = [int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return f"Color({v[0]*k:.3f}, {v[1]*k:.3f}, {v[2]*k:.3f}, {a:g})"


def num(v):
    return f"{v:g}"


def vec(x, y):
    return f"Vector2({num(x)}, {num(y)})"


EXT = [
    ("player", "PackedScene", "res://Entities/player/player.tscn"),
    ("pause", "PackedScene", "res://Interface/Menus/PauseMenu.tscn"),
    ("trans", "PackedScene", "res://levels/Assets/level_transition.tscn"),
    ("spawn", "PackedScene", "res://levels/Assets/level_spawn.tscn"),
    ("gate", "PackedScene", "res://levels/Blockout/ability_gate.tscn"),
    ("hatch", "PackedScene", "res://levels/Blockout/drop_hatch.tscn"),
    ("upgrade", "PackedScene", "res://Items/Upgrades/upgrade.tscn"),
    ("missiles", "PackedScene", "res://Items/Upgrades/missiles.tscn"),
    ("health", "PackedScene", "res://Items/Upgrades/health.tscn"),
    ("gamboo", "PackedScene", "res://Entities/ennemy/gamboo.tscn"),
    ("anchor", "PackedScene", "res://levels/Assets/grapple_anchor.tscn"),
    ("bg1", "Texture2D", "res://levels/Assets/Parallax Cave/1.png"),
    ("bg2", "Texture2D", "res://levels/Assets/Parallax Cave/2.png"),
    ("bg4", "Texture2D", "res://levels/Assets/Parallax Cave/4.png"),
    ("bg5", "Texture2D", "res://levels/Assets/Parallax Cave/5.png"),
    ("bg7", "Texture2D", "res://levels/Assets/Parallax Cave/7.png"),
]


class Scene:
    def __init__(self):
        self.shapes, self.nodes, self.names = {}, [], set()

    def shape(self, w, h):
        key = (w, h)
        if key not in self.shapes:
            self.shapes[key] = f"Rect_{num(w)}x{num(h)}".replace(".", "_")
        return f'SubResource("{self.shapes[key]}")'

    def node(self, name, parent, type_=None, ext=None, groups=None, index=None, **props):
        base, i = name, 2
        while (parent, name) in self.names:
            name, i = f"{base}{i}", i + 1
        self.names.add((parent, name))
        head = f'[node name="{name}"'
        if type_:
            head += f' type="{type_}"'
        if parent is not None:
            head += f' parent="{parent}"'
        if index is not None:
            head += f' index="{index}"'
        if groups:
            head += ' groups=[' + ", ".join(f'"{g}"' for g in groups) + ']'
        if ext:
            head += f' instance=ExtResource("{ext}")'
        self.nodes.append("\n".join([head + "]"] + [f"{k} = {v}" for k, v in props.items()]))
        return name if parent in (None, ".") else f"{parent}/{name}"

    def body(self, name, parent, cx, cy, w, h, color, one_way=False):
        p = self.node(name, parent, "StaticBody2D", position=vec(cx, cy))
        extra = {"one_way_collision": "true"} if one_way else {}
        self.node("CollisionShape2D", p, "CollisionShape2D", shape=self.shape(w, h), **extra)
        self.node("MeshInstance2D", p, "MeshInstance2D", modulate=color,
                  scale=vec(w, h), mesh='SubResource("Quad")')

    def quad(self, name, parent, cx, cy, w, h, color):
        self.node(name, parent, "MeshInstance2D", modulate=color, position=vec(cx, cy),
                  scale=vec(w, h), mesh='SubResource("Quad")')

    def label(self, parent, x, y, text, color, size=14, width=None):
        extra = {}
        if width:
            extra = {"offset_right": num(x + width), "horizontal_alignment": "1"}
        self.node("Label", parent, "Label", offset_left=num(x), offset_top=num(y), **extra,
                  **{"theme_override_colors/font_color": color,
                     "theme_override_font_sizes/font_size": size,
                     "text": '"' + text.replace('"', "'") + '"'})


def segments(lo, hi, holes):
    """Decoupe [lo, hi] en segments pleins autour des trous (a, b)."""
    out, cur = [], lo
    for a, b in sorted(holes):
        if a > cur:
            out.append((cur, a))
        cur = max(cur, b)
    if hi > cur:
        out.append((cur, hi))
    return out


def build(room):
    s, col = Scene(), ZONES[room.zone]["color"]
    wall, plat, thin = rgb(col, .2), rgb(col, .7), rgb(col, 1)
    iw, ih, c = room.iw, room.ih, room.ceil
    W, H = room.w * T, room.h * T
    left, top = -WALL * T, -(ih + c) * T
    bottom, right = FLOOR * T, (iw + WALL) * T
    mid = (left + W / 2, top + H / 2)
    s.node(slug(room.name), None, "Node2D")

    # Decor : meme empilement parallax que Chambre_eveil, agrandi si la salle est haute.
    k = max(.65, round(H / 1080 + .01, 3))
    s.node("parallax", ".", "Node2D", modulate=rgb(col, .45), z_index=-20)
    for tex, scroll in (("bg1", .1), ("bg2", .2), ("bg4", .3), ("bg5", .5), ("bg7", .7)):
        p = s.node(f"Couche_{tex}", "parallax", "Parallax2D", scale=vec(k, k),
                   scroll_scale=vec(scroll, 1), repeat_size=vec(1920, 0), repeat_times=3)
        s.node("Sprite2D", p, "Sprite2D", position=vec(0, round(mid[1] / k)),
               texture=f'ExtResource("{tex}")')
    if room.decor:
        s.node("Decor", ".", "Node2D", z_index=-10)
        for r in room.decor:
            s.quad("Fond", "Decor", *room.rect(*r), rgb(col, .45, .35))

    # Murs, sol, plafond, perces par les portes.
    s.node("Murs", ".", "Node2D")
    for side, x0 in (("L", -WALL), ("R", iw)):
        holes = [(d.pos, d.pos + 3) for d in room.doors if d.side == side]
        for a, b in segments(-FLOOR, ih + c, holes):
            s.body("Mur_gauche" if side == "L" else "Mur_droit", "Murs",
                   *room.rect(x0, a, WALL, b - a), wall)
    for name, side, e0, h in (("Sol", "D", -FLOOR, FLOOR), ("Plafond", "U", ih, c)):
        holes = [(d.pos, d.pos + 3) for d in room.doors if d.side == side]
        for a, b in segments(0, iw, holes):
            s.body(name, "Murs", *room.rect(a, e0, b - a, h), wall)
    # Bouchons invisibles derriere les portes : on ne tombe jamais hors de la salle.
    s.node("Bouchons", ".", "Node2D", visible="false")
    for d in room.doors:
        if d.side in "LR":
            r = room.rect(-WALL - 1 if d.side == "L" else iw + WALL, d.pos - 1, 1, 5)
        else:
            r = room.rect(d.pos - 1, -FLOOR - 1 if d.side == "D" else ih + c, 5, 1)
        s.body("Bouchon", "Bouchons", *r, wall)

    s.node("Plateformes", ".", "Node2D")
    for name, *r in room.solids:
        s.body(name, "Plateformes", *room.rect(*r), wall if name == "Plafond" else plat)
    for x, w, e in room.thins:
        cx, y, pw, _ = room.rect(x, e, w, 0)
        s.body("Traversable", "Plateformes", cx, y + 5, pw, 10, thin, one_way=True)

    s.node("Portes", ".", "Node2D")
    s.node("Spawns", ".", "Node2D", visible="false")
    notes, edits = [], []
    for d in room.doors:
        tag = slug(INFO[d.to][4])
        if d.side in "LR":
            sx = -1 if d.side == "L" else 1
            cx = left + 24 if d.side == "L" else right - 24
            cy = -d.pos * T - 48
            size, ext_dir = (48, 96), (sx, 0)
            gx = -16 if d.side == "L" else iw * T + 16
            gate_pos, gate_size = (gx, cy), (32, 96)
            sp = ((1.5 if d.side == "L" else iw - 1.5) * T, -d.pos * T - 20)
            lx = 4 if d.side == "L" else iw * T - 164
            notes.append((lx, cy - 74, f"{'< ' if sx < 0 else ''}{INFO[d.to][4]}"
                          f"{' >' if sx > 0 else ''}", 160))
        else:
            up = d.side == "U"
            cx = (d.pos + 1.5) * T
            th = 72 if up and d.gate else 48
            cy = top + th / 2 if up else bottom - 24
            size, ext_dir = (96, th), (0, -1 if up else 1)
            gate_pos, gate_size = (cx, -ih * T - 8), (96, 16)
            lvl = ih - (3 if d.gate else 4) if up else 0
            sp = (cx, -lvl * T - 20)
            notes.append((cx - 90, (-lvl if up else 0) * T - 84 + (24 if up else 0),
                          f"{'^' if up else 'v'} {INFO[d.to][4]}", 180))
        t = s.node(f"Vers_{tag}", "Portes", ext="trans", position=vec(cx, cy),
                   target_scene=f'"{res_path(d.to)}"', target_spawn=f'&"from_{room.id}"',
                   exit_direction=vec(*ext_dir), visual_size=vec(*size))
        edits.append(t)
        s.node("CollisionShape2D", t, index=0, shape=s.shape(*size))
        if d.side == "D":
            s.node("Trappe", "Portes", ext="hatch", modulate=thin, position=vec(cx, 4))
        if d.gate:
            codes = gate_codes(d.gate)
            boss = "BOSS" in d.gate
            main = "#FF9AAE" if boss else ABILITIES[codes[0]][1]
            props = {"position": vec(*gate_pos), "size": vec(*gate_size), "color": rgb(main)}
            if codes:
                props["required"] = f"Array[int]([{', '.join(str(ENUM[x]) for x in codes)}])"
            if boss:
                props["needs_boss_defeated"] = "true"
            s.node("Verrou_" + slug(d.gate), "Portes", ext="gate", **props)
            wide = 160
            gy = gate_pos[1] - 100 if d.side in "LR" else gate_pos[1] + 8
            gx = lx if d.side in "LR" else cx - wide / 2
            notes.append((gx, gy, f"[{d.gate}]", wide))
        s.node(f"Depuis_{tag}", "Spawns", ext="spawn", position=vec(*sp),
               spawn_id=f'&"from_{d.to}"')
    sx, se = room.start_cell()
    start = vec((sx + .5) * T, -se * T - 20)
    s.node("Depart", "Spawns", ext="spawn", position=start, is_default="true")

    s.node("Objets", ".", "Node2D")
    s.node("Ennemis", ".", "Node2D")
    for k_, x, e in room.things:
        cx, y = (x + .5) * T, -e * T
        if k_ == "I":
            it = room.item
            if it == "ET":
                s.node("Reserve_energie", "Objets", ext="health", position=vec(cx, y - 20))
            elif it == "RT":
                s.node("Reserve_missiles", "Objets", ext="missiles", position=vec(cx, y - 20))
            else:
                s.node("Upgrade_" + slug(ABILITIES[it][0]), "Objets", ext="upgrade",
                       position=vec(cx, y - 20), ability=ENUM[it])
            notes.append((cx - 80, y - 70, ABILITIES[it][0], 160))
        elif k_ == "S":
            s.quad("Relais_sauvegarde", "Objets", cx, y - 32, 24, 64, "Color(0.61, 0.91, 0.77, 0.8)")
            notes.append((cx - 80, y - 92, "SAUVEGARDE", 160))
        elif k_ == "G":
            s.node("gamboo", "Ennemis", ext="gamboo", position=vec(cx, y - 34))
        elif k_ == "X":
            s.node("Boss_provisoire", "Ennemis", ext="gamboo", groups=["boss"],
                   position=vec(cx, y - 70), scale=vec(2, 2), health=200)
            notes.append((cx - 120, y - 190, "BOSS : " + room.name, 240))
        elif k_ == "A":
            s.node("GrappleAnchor", "Objets", ext="anchor", position=vec(cx, y - 16))

    if room.fluids:
        s.node("Fluides", ".", "Node2D", z_index=10)
        for kind, x, w, e in room.fluids:
            water = kind == "W"
            s.quad("Eau" if water else "Lave", "Fluides", *room.rect(x, 0, w, e),
                   "Color(0.25, 0.55, 1, 0.22)" if water else "Color(1, 0.35, 0.05, 0.55)")

    s.node("Annotations", ".", "Node2D", z_index=20)
    s.label("Annotations", iw * T / 2 - 200, -ih * T + 6,
            f"{ZONES[room.zone]['name']} - {room.name}", rgb(col), 16, 400)
    for x, y, text, width in notes:
        s.label("Annotations", x, y, text, "Color(1, 1, 1, 0.75)", 11, width)
    for x, e, text in room.notes:
        s.label("Annotations", x * T, -e * T, text, rgb(col, 1, .7), 13)

    s.node("player", ".", ext="player", position=start)
    s.node("PauseMenu", ".", ext="pause", visible="false")
    s.node("RoomBounds", ".", "StaticBody2D", visible="false", collision_layer=0, collision_mask=0)
    s.node("CollisionShape2D", "RoomBounds", "CollisionShape2D", position=vec(*mid),
           shape=s.shape(W, H))

    body = "\n\n".join(s.nodes)
    used = [e for e in EXT if f'ExtResource("{e[0]}")' in body]
    out = ["[gd_scene format=3]", "\n".join(
        f'[ext_resource type="{t}" path="{p}" id="{i}"]' for i, t, p in used),
        '[sub_resource type="QuadMesh" id="Quad"]']
    out += [f'[sub_resource type="RectangleShape2D" id="{n}"]\nsize = {vec(*k)}'
            for k, n in s.shapes.items()]
    out.append(body)
    out += [f'[editable path="{e}"]' for e in edits]
    return "\n\n".join(out) + "\n"


# ---------------------------------------------------------------------------
# Planches d'apercu
# ---------------------------------------------------------------------------

def preview(rooms):
    from PIL import Image, ImageDraw
    from generate_map_layout import font
    S = 9
    out_dir = os.path.join(ROOT, "docs", "blockout")
    os.makedirs(out_dir, exist_ok=True)
    for zid, z in ZONES.items():
        rs = [r for r in rooms.values() if r.zone == zid]
        rows, x, y, rowh, place = [], 20, 70, 0, []
        for r in rs:
            w, h = r.w * S, r.h * S + 26
            if x + w > 1900:
                x, y, rowh = 20, y + rowh + 16, 0
            place.append((r, x, y))
            x, rowh = x + w + 20, max(rowh, h)
        img = Image.new("RGB", (1920, y + rowh + 20), (13, 17, 25))
        d = ImageDraw.Draw(img)
        base = tuple(int(z["color"][i:i + 2], 16) for i in (1, 3, 5))
        shade = lambda k: tuple(int(v * k) for v in base)
        d.text((20, 18), z["name"], font=font(28, True), fill=base)
        for r, ox, oy in place:
            d.text((ox, oy), r.name, font=font(14, True), fill=(230, 236, 248))
            oy += 24
            fx = lambda v: ox + (v + WALL) * S
            fy = lambda e: oy + (r.ih + r.ceil - e) * S

            def box(x, e, w, h, fill):
                d.rectangle((fx(x), fy(e + h), fx(x + w) - 1, fy(e) - 1), fill=fill)
            box(-WALL, -FLOOR, r.w, r.h, shade(.3))
            box(0, 0, r.iw, r.ih, (20, 26, 37))
            for q in r.decor:
                box(*q, shade(.2))
            for k, x, w, e in r.fluids:
                box(x, 0, w, e, (28, 52, 96) if k == "W" else (150, 55, 15))
            for name, *q in r.solids:
                box(*q, shade(.3) if name == "Plafond" else shade(.6))
            for x, w, e in r.thins:
                d.rectangle((fx(x), fy(e), fx(x + w) - 1, fy(e) + 2), fill=base)
            for dr in r.doors:
                if dr.side in "LR":
                    q = (-WALL if dr.side == "L" else r.iw, dr.pos, WALL, 3)
                else:
                    q = (dr.pos, -FLOOR if dr.side == "D" else r.ih, 3, FLOOR if dr.side == "D" else r.ceil)
                box(*q, (60, 170, 200))
                if dr.gate:
                    g = {"L": (-1, dr.pos, 1, 3), "R": (r.iw, dr.pos, 1, 3)}.get(
                        dr.side, (dr.pos, r.ih, 3, 1))
                    box(*g, (255, 90, 110))
            for k, x, e in r.things:
                c, t = {"I": ((255, 220, 80), r.item), "S": ((150, 240, 200), "S"),
                        "G": ((255, 120, 90), ""), "X": ((255, 60, 60), "BOSS"),
                        "A": ((255, 255, 255), "")}[k]
                m = 9 if k == "X" else 4
                cx, cy = fx(x + .5), fy(e) - m
                d.ellipse((cx - m, cy - m, cx + m, cy + m), fill=c)
                if t:
                    d.text((cx - 8, cy - m - 14), t, font=font(10, True), fill=c)
        img.save(os.path.join(out_dir, f"{FOLDERS[zid].lower()}.png"))


def main():
    args = sys.argv[1:]
    rooms = load_rooms()
    bad = 0
    with Pool(min(3, os.cpu_count() or 1)) as pool:
        for r, errs in zip(rooms.values(), pool.map(Room.check, rooms.values(), 4)):
            for e in errs:
                bad += 1
                print(f"{r.id} : {e}")
    lost, order = check_world(rooms)
    print("Ordre des objets :", " ".join(f"{i}({r})" for r, i in order))
    if lost:
        bad += 1
        print("Salles inaccessibles :", lost)
    print(f"{len(rooms)} salles, {sum(len(r.doors) for r in rooms.values()) // 2} "
          f"liaisons, {bad} probleme(s)")
    if "--check" in args:
        return bad > 0
    if "--preview" in args:
        preview(rooms)
        return 0
    if bad:
        print("Rien n'a ete ecrit.")
        return 1
    only = [a for a in args if not a.startswith("-")]
    done = kept = 0
    for rid in only or rooms:
        path = os.path.join(LEVELS, *res_path(rid)[len("res://levels/"):].split("/"))
        if os.path.exists(path) and "--force" not in args:
            kept += 1
            continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(build(rooms[rid]))
        done += 1
    print(f"{done} salle(s) ecrite(s), {kept} conservee(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())

"""Generates the ASCENDANTS character art as SVG (one source for the Design canvas and the game).

Flat chibi style: 3 heads tall, dark outline, one shade tone, element colour accents.
Run: python3 make_art.py  -> writes out/<id>.svg
"""
import os

OL = "#2b2140"   # outline
SW = 3.5         # outline width
OUT = os.path.join(os.path.dirname(__file__), "out")

SKIN = {"light": ("#ffd9bf", "#f0b998"), "tan": ("#e9b48a", "#cf9268"), "deep": ("#9a6845", "#7d5233")}


def el(tag, **a):
    attrs = " ".join(f'{k.rstrip("_").replace("_", "-")}="{v}"' for k, v in a.items())
    return f"<{tag} {attrs}/>"


def path(d, fill, stroke=OL, sw=SW, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'


def limb(x1, y1, x2, y2, color, w):
    return (f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{OL}" stroke-width="{w + 2 * SW}" stroke-linecap="round"/>'
            f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="{w}" stroke-linecap="round"/>')


def circle(cx, cy, r, fill, stroke=OL, sw=SW, opacity=1):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" opacity="{opacity}"/>'


def ellipse(cx, cy, rx, ry, fill, stroke="none", sw=0, opacity=1, rot=0):
    t = f' transform="rotate({rot} {cx} {cy})"' if rot else ""
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" opacity="{opacity}"{t}/>'


def svg(body, w=240, h=300):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">{body}</svg>'


# ------------------------------------------------------------------ hero builder

def hero(c):
    """c: dict with skin, hair, hair_style, eye, outfit, outfit2, boots, wide, back[], front[], head_top[]"""
    sk, sk2 = SKIN[c.get("skin", "light")]
    wide = c.get("wide", 0)
    o = []
    o.append(ellipse(120, 288, 62 + wide, 9, "#000000", opacity=0.25))
    o += c.get("back", [])
    # hair behind head
    if c.get("hair_back"):
        o.append(path(c["hair_back"], c["hair"]))
    # legs + boots
    o.append(limb(108 - wide / 3, 232, 106 - wide / 3, 266, c.get("legs", "#3b3355"), 17))
    o.append(limb(132 + wide / 3, 232, 134 + wide / 3, 266, c.get("legs", "#3b3355"), 17))
    for bx in (104 - wide / 3, 136 + wide / 3):
        o.append(path(f"M{bx - 14} 282 Q{bx - 15} 262 {bx - 8} 260 L{bx + 8} 260 Q{bx + 14} 264 {bx + 16} 282 Z", c.get("boots", "#4a3424")))
    # arms (behind torso edge)
    ax = 84 - wide
    o.append(limb(ax + 4, 172, ax - 6, 222, c["outfit"], 18))
    o.append(limb(240 - ax - 4, 172, 240 - ax + 6, 222, c["outfit"], 18))
    # torso
    o.append(path(f"M{88 - wide} 168 Q120 154 {152 + wide} 168 L{158 + wide} 242 Q120 252 {82 - wide} 242 Z", c["outfit"]))
    o.append(path(f"M{88 - wide + 6} 200 L{152 + wide - 6} 200 L{154 + wide - 4} 214 L{86 - wide + 4} 214 Z", c.get("belt", "#5a3e2b"), sw=2.5))
    o.append(path(f"M110 162 L120 196 L130 162", "none", stroke=c.get("outfit2", "#ffffff"), sw=4))
    o += c.get("torso", [])
    # hands
    o.append(circle(ax - 7, 226, 10, sk))
    o.append(circle(240 - ax + 7, 226, 10, sk))
    o += c.get("hands", [])
    # head
    o.append(circle(120, 104, 56, sk))
    o.append(ellipse(120, 140, 34, 10, sk2, opacity=0.45))
    # ears
    o.append(ellipse(64, 112, 8, 11, sk, OL, SW))
    o.append(ellipse(176, 112, 8, 11, sk, OL, SW))
    # face
    eye = c["eye"]
    for ex in (100, 140):
        o.append(ellipse(ex, 116, 10, 13, OL))
        o.append(ellipse(ex, 119, 7.5, 9.5, eye))
        o.append(ellipse(ex, 122, 5, 5, OL, opacity=0.55))
        o.append(circle(ex - 3, 111, 3.6, "#ffffff", "none", 0))
        o.append(circle(ex + 3, 124, 1.8, "#ffffff", "none", 0))
    o.append(ellipse(88, 134, 8, 4.5, "#ff8a8a", opacity=0.45))
    o.append(ellipse(152, 134, 8, 4.5, "#ff8a8a", opacity=0.45))
    o.append(path(c.get("mouth", "M112 138 Q120 145 128 138"), "none", sw=3))
    if c.get("brows"):
        o.append(path(c["brows"], "none", sw=3.5))
    # hair front
    o.append(path(c["hair_front"], c["hair"]))
    if c.get("hair_shine"):
        o.append(path(c["hair_shine"], "none", stroke="#ffffff", sw=3, extra='opacity="0.45"'))
    o += c.get("head_top", [])
    o += c.get("front", [])
    return svg("".join(o))


# ------------------------------------------------------------------ hair shapes

SPIKY = ("M62 112 L52 74 L76 80 L70 40 L98 62 L104 24 L124 54 L142 22 L148 58 L174 38 L166 78 L190 72 L178 112 "
         "L168 96 L156 80 L146 98 L132 76 L120 98 L106 76 L94 98 L82 80 L72 100 Z")
SPIKY_SHINE = "M96 50 Q110 42 124 46"
LONG_BACK = "M58 96 Q46 170 72 206 Q92 214 98 194 L142 194 Q148 214 168 206 Q194 170 182 96 Q172 38 120 38 Q68 38 58 96 Z"
LONG_FRONT = "M62 104 Q62 46 120 44 Q178 46 178 104 Q164 76 142 84 Q130 64 114 80 Q94 66 82 86 Q70 90 62 104 Z"
SHORT = "M64 100 Q62 46 120 44 Q178 46 176 100 Q164 74 120 72 Q76 74 64 100 Z"
BEARD = "M76 120 Q78 164 120 168 Q162 164 164 120 Q152 146 132 142 Q120 150 108 142 Q88 146 76 120 Z"
SWEEP = "M62 104 Q58 46 122 42 Q182 46 178 100 Q170 82 150 78 Q138 92 112 84 Q96 96 80 88 Q70 96 62 104 Z"


def flame(cx, cy, s, c1="#ff7a2f", c2="#ffd23f"):
    d = f"M{cx} {cy - 22 * s} Q{cx + 14 * s} {cy - 4 * s} {cx + 9 * s} {cy + 8 * s} Q{cx} {cy + 14 * s} {cx - 9 * s} {cy + 8 * s} Q{cx - 14 * s} {cy - 4 * s} {cx} {cy - 22 * s} Z"
    d2 = f"M{cx} {cy - 10 * s} Q{cx + 7 * s} {cy} {cx + 4 * s} {cy + 7 * s} Q{cx} {cy + 10 * s} {cx - 4 * s} {cy + 7 * s} Q{cx - 7 * s} {cy} {cx} {cy - 10 * s} Z"
    return path(d, c1, sw=2.5) + path(d2, c2, stroke="none", sw=0)


def sword(x, y, length, angle, blade="#dfe6f2", hilt="#5a3e2b", width=9):
    return (f'<g transform="rotate({angle} {x} {y})">'
            + path(f"M{x - width / 2} {y - 6} L{x - width / 2} {y - length} L{x} {y - length - 12} L{x + width / 2} {y - length} L{x + width / 2} {y - 6} Z", blade)
            + path(f"M{x - 15} {y - 8} L{x + 15} {y - 8} L{x + 15} {y - 1} L{x - 15} {y - 1} Z", hilt, sw=2.5)
            + path(f"M{x - 4} {y} L{x + 4} {y} L{x + 4} {y + 16} L{x - 4} {y + 16} Z", hilt, sw=2.5)
            + "</g>")


def staff(x, top, bottom, orb, orb_r=14, wood="#8a5a35"):
    return limb(x, top + orb_r, x, bottom, wood, 7) + circle(x, top, orb_r, orb) + circle(x - orb_r / 3, top - orb_r / 3, orb_r / 4, "#ffffff", "none", 0)


def sparkles(points, color, r=4):
    out = []
    for (x, y) in points:
        out.append(path(f"M{x} {y - r * 2} L{x + r / 2} {y - r / 2} L{x + r * 2} {y} L{x + r / 2} {y + r / 2} L{x} {y + r * 2} L{x - r / 2} {y + r / 2} L{x - r * 2} {y} L{x - r / 2} {y - r / 2} Z", color, stroke="none", sw=0))
    return out


# ------------------------------------------------------------------ heroes

def kael(form):
    c = dict(skin="light", hair="#e8552c", hair_front=SPIKY, hair_shine=SPIKY_SHINE, eye="#ff7a2f",
             outfit="#2e2a44", outfit2="#ff9a3d", legs="#252238", boots="#3a2a22",
             brows="M90 98 L108 102 M150 98 L132 102",
             mouth="M112 138 Q121 144 129 136")
    scarf = path("M84 164 Q120 182 156 164 L160 176 Q120 196 80 176 Z", "#ff7a2f") + path("M146 176 L170 214 L156 216 L138 184 Z", "#ff7a2f")
    if form == "base":
        c["torso"] = [scarf]
        c["hands"] = [sword(178, 226, 70, 18)]
    elif form == "A":  # Blaze Duelist
        c["outfit"] = "#8f1f2a"; c["outfit2"] = "#ffd23f"; c["belt"] = "#2b1a1a"
        c["back"] = [path("M84 200 L60 282 L104 270 Z", "#6e1620"), path("M156 200 L180 282 L136 270 Z", "#6e1620")]
        c["torso"] = [scarf.replace("#ff7a2f", "#ffd23f"),
                      path("M100 168 L106 240 M140 168 L134 240", "none", stroke="#ffd23f", sw=3)]
        c["hands"] = [sword(180, 226, 96, 14, blade="#ffe7a8", hilt="#2b1a1a", width=6), flame(196, 150, 0.9), flame(204, 176, 0.6)]
        c["head_top"] = [flame(104, 30, 0.7, "#ff7a2f", "#fff1b8"), flame(142, 26, 0.75, "#ff7a2f", "#fff1b8")]
        c["front"] = sparkles([(40, 90), (206, 70), (30, 200)], "#ffd23f")
    else:  # Ash Ronin
        c["outfit"] = "#6b6878"; c["outfit2"] = "#c43b3b"; c["belt"] = "#c43b3b"; c["hair"] = "#3a3346"
        c["hair_front"] = SHORT
        c["head_top"] = [circle(120, 38, 15, "#3a3346"), path("M108 44 L132 44", "none", stroke="#c43b3b", sw=4)]
        c["torso"] = [path("M88 168 L120 214 L152 168", "none", stroke="#4a4757", sw=5)]
        c["hands"] = [sword(176, 226, 104, 28, blade="#e9eef5", hilt="#c43b3b", width=7)]
        c["front"] = [circle(x, y, r, "#9a97a8", "none", 0, 0.7) for (x, y, r) in [(36, 100, 5), (48, 160, 3), (200, 120, 4), (214, 190, 3), (30, 230, 4), (190, 60, 3)]]
    return hero(c)


def mira(form):
    c = dict(skin="light", hair="#3a8fe0", hair_back=LONG_BACK, hair_front=LONG_FRONT, eye="#3da5ff",
             outfit="#f1f5fb", outfit2="#3da5ff", legs="#d9e4f2", boots="#3a6ea8", belt="#3da5ff",
             hair_shine="M92 54 Q110 46 128 48", mouth="M113 138 Q120 143 127 138")
    if form == "base":
        c["torso"] = [path("M82 238 Q120 262 158 238 L162 256 Q120 274 78 256 Z", "#d9e4f2")]
        c["hands"] = [staff(66, 140, 262, "#3da5ff")]
    elif form == "A":  # Spring Sage
        c["outfit"] = "#e4f4e6"; c["outfit2"] = "#46b97a"; c["belt"] = "#46b97a"; c["hair"] = "#2f9e9a"
        c["head_top"] = [circle(x, y, 7, col, OL, 2.5) for (x, y, col) in [(78, 70, "#ff9fc4"), (94, 54, "#ffffff"), (112, 46, "#ffd23f"), (130, 46, "#ff9fc4"), (148, 54, "#ffffff"), (164, 70, "#ffd23f")]]
        leaf = path("M66 112 Q44 92 50 70 Q72 80 66 112 Z", "#46b97a", sw=2.5) + path("M66 112 Q88 92 82 70 Q60 80 66 112 Z", "#6fd49b", sw=2.5)
        c["hands"] = [limb(66, 120, 66, 262, "#8a5a35", 7), leaf, circle(66, 118, 10, "#ff9fc4")]
        c["front"] = sparkles([(36, 200), (204, 96), (196, 210)], "#9ff0c0")
    else:  # Tide Oracle
        c["outfit"] = "#1f4f8f"; c["outfit2"] = "#7fd6ff"; c["belt"] = "#7fd6ff"
        c["back"] = [path("M54 110 Q50 40 120 34 Q190 40 186 110 L196 200 Q120 186 44 200 Z", "#173d70")]
        c["head_top"] = [path("M76 66 Q120 40 164 66", "none", stroke="#f5e6c8", sw=6), circle(120, 52, 8, "#f5e6c8")]
        c["front"] = [ellipse(120, 214, 92, 22, "none", "#7fd6ff", 3, 0.8), ellipse(120, 214, 108, 28, "none", "#7fd6ff", 2, 0.45)]
        c["hands"] = [circle(58, 210, 13, "#7fd6ff"), circle(182, 210, 13, "#7fd6ff")]
    return hero(c)


def brask(form):
    c = dict(skin="deep", hair="#3b2a20", hair_front=SHORT, eye="#c49a6c", wide=10,
             outfit="#8a6a4a", outfit2="#d9b98a", legs="#4a3a2e", boots="#3a2a1e", belt="#3a2a1e",
             brows="M88 100 L110 104 M152 100 L130 104", mouth="M112 150 Q120 154 128 150")
    pauldrons = path("M60 160 Q66 140 92 150 L94 176 Q72 182 60 176 Z", "#9b8f84") + path("M180 160 Q174 140 148 150 L146 176 Q168 182 180 176 Z", "#9b8f84")
    if form == "base":
        c["head_top"] = [path(BEARD, "#3b2a20")]
        c["torso"] = [pauldrons]
        c["front"] = [circle(70, 222, 36, "#9b8f84"), circle(70, 222, 24, "#c49a6c", OL, 2.5), circle(70, 222, 8, "#6d6157")]
    elif form == "A":  # Granite Warden
        c["head_top"] = [path(BEARD, "#3b2a20"), path("M60 100 Q60 36 120 34 Q180 36 180 100 Q150 86 120 86 Q90 86 60 100 Z", "#9b8f84"),
                         path("M120 34 L120 86", "none", stroke="#6d6157", sw=4)]
        c["back"] = [path("M80 170 L62 286 L178 286 L160 170 Z", "#5a7a4a")]
        c["torso"] = [pauldrons]
        c["front"] = [path("M34 160 Q34 150 44 150 L100 150 Q110 150 110 160 L110 262 Q72 290 34 262 Z", "#8a8178"),
                      path("M72 180 L72 240 M56 196 L88 196 M60 224 L84 224", "none", stroke="#7fd6ff", sw=4)]
    else:  # Quake Brute
        c["outfit"] = "#6d5a48"
        c["head_top"] = [path(BEARD, "#3b2a20"), path("M74 60 L66 40 L84 52 M166 60 L174 40 L156 52", "none", sw=4)]
        c["torso"] = [pauldrons, path("M98 170 L110 190 L102 206 L116 226 M142 172 L134 194 L144 212", "none", stroke="#ffd23f", sw=3.5)]
        c["hands"] = [path("M42 206 Q42 192 56 192 L84 192 Q96 192 96 206 L96 240 Q96 252 84 252 L56 252 Q42 252 42 240 Z", "#9b8f84"),
                      path("M144 206 Q144 192 158 192 L186 192 Q198 192 198 206 L198 240 Q198 252 186 252 L158 252 Q144 252 144 240 Z", "#9b8f84"),
                      path("M52 214 L86 214 M154 214 L188 214", "none", stroke="#ffd23f", sw=3)]
    return hero(c)


def zephy(form):
    tails = [ellipse(56, 132, 16, 38, "#5fe0a0", OL, SW, rot=-18), ellipse(184, 132, 16, 38, "#5fe0a0", OL, SW, rot=18)]
    c = dict(skin="tan", hair="#5fe0a0", hair_front=SWEEP, eye="#2fbf7a", back=tails,
             outfit="#e8fff3", outfit2="#2fbf7a", legs="#2f6f55", boots="#2f6f55", belt="#2fbf7a",
             mouth="M112 137 Q121 146 130 136", hair_shine="M98 52 Q114 44 130 46")
    goggles = circle(100, 70, 11, "#ffd23f") + circle(140, 70, 11, "#ffd23f") + path("M111 70 L129 70", "none", sw=4)
    leaves = [path(f"M{x} {y} Q{x + 10} {y - 12} {x + 20} {y} Q{x + 10} {y + 8} {x} {y} Z", "#5fe0a0", sw=2) for (x, y) in [(24, 90), (196, 120), (30, 210), (190, 230)]]
    if form == "base":
        c["head_top"] = [goggles]
        c["back"] = tails + [path("M86 166 L60 250 L120 236 L180 250 L154 166 Z", "#2fbf7a")]
        c["front"] = leaves
    elif form == "A":  # Sky Herald
        wing_l = path("M84 176 Q20 120 8 170 Q30 168 22 196 Q44 186 40 214 Q66 200 84 206 Z", "#ffffff")
        wing_r = path("M156 176 Q220 120 232 170 Q210 168 218 196 Q196 186 200 214 Q174 200 156 206 Z", "#ffffff")
        c["back"] = tails + [wing_l, wing_r]
        c["head_top"] = [goggles.replace("#ffd23f", "#ffffff"), path("M96 40 L120 24 L144 40", "none", stroke="#ffd23f", sw=5)]
        c["hands"] = [path("M180 230 L204 196 L216 204 L190 234 Z", "#ffd23f"), ellipse(214, 196, 9, 14, "#ffd23f", OL, 2.5, rot=35)]
        c["front"] = sparkles([(30, 80), (210, 70)], "#ffffff")
    else:  # Storm Jester
        c["outfit"] = "#6b3fa0"; c["outfit2"] = "#5fe0a0"; c["belt"] = "#5fe0a0"
        c["back"] = tails
        c["torso"] = [path("M100 172 L110 186 L100 200 L90 186 Z M140 172 L150 186 L140 200 L130 186 Z", "#5fe0a0", sw=2)]
        c["head_top"] = [path("M64 84 Q60 40 120 40 Q100 20 60 30 Q40 40 30 76 Z", "#6b3fa0"),
                         path("M176 84 Q180 40 120 40 Q140 20 180 30 Q200 40 210 76 Z", "#5fe0a0"),
                         circle(30, 80, 8, "#ffd23f"), circle(210, 80, 8, "#ffd23f")]
        swirl = "M20 220 Q40 190 70 210 Q90 226 110 206 M150 226 Q180 196 220 216"
        c["front"] = [path(swirl, "none", stroke="#5fe0a0", sw=4, extra='opacity="0.8"')] + leaves[:2]
    return hero(c)


# ------------------------------------------------------------------ enemies

def face(cx, cy, s, eye="#ff3b3b", grin=True):
    o = []
    for dx in (-14, 14):
        o.append(ellipse(cx + dx * s, cy, 8 * s, 10 * s, OL))
        o.append(ellipse(cx + dx * s, cy + 1 * s, 5 * s, 6 * s, eye))
        o.append(circle(cx + dx * s - 2 * s, cy - 3 * s, 2 * s, "#ffffff", "none", 0))
    o.append(path(f"M{cx - 22 * s} {cy - 16 * s} L{cx - 6 * s} {cy - 9 * s} M{cx + 22 * s} {cy - 16 * s} L{cx + 6 * s} {cy - 9 * s}", "none", sw=3.5))
    if grin:
        o.append(path(f"M{cx - 14 * s} {cy + 16 * s} Q{cx} {cy + 26 * s} {cx + 14 * s} {cy + 16 * s} Z", "#ffffff", sw=2.5))
    return o


def imp():
    o = [ellipse(120, 286, 48, 8, "#000000", opacity=0.25)]
    o.append(path("M72 150 Q20 110 26 170 Q44 160 50 186 Q64 170 80 182 Z", "#7a1f2a"))
    o.append(path("M168 150 Q220 110 214 170 Q196 160 190 186 Q176 170 160 182 Z", "#7a1f2a"))
    o.append(path("M150 230 Q200 250 196 200", "none", stroke=OL, sw=9) + path("M150 230 Q200 250 196 200", "none", stroke="#e0452e", sw=4))
    o.append(flame(196, 196, 0.8))
    o.append(limb(104, 240, 100, 270, "#c23a2c", 14) + limb(136, 240, 140, 270, "#c23a2c", 14))
    o.append(path("M72 170 Q72 100 120 100 Q168 100 168 170 Q168 246 120 248 Q72 246 72 170 Z", "#e0452e"))
    o.append(ellipse(120, 200, 30, 26, "#ff8a5c", opacity=0.6))
    o.append(path("M86 112 L74 74 L102 104 Z", "#f5e6c8") + path("M154 112 L166 74 L138 104 Z", "#f5e6c8"))
    o += face(120, 152, 1.0, "#ffd23f")
    o.append(flame(120, 92, 0.9))
    return svg("".join(o))


def grunt():
    o = [ellipse(120, 288, 70, 9, "#000000", opacity=0.25)]
    o.append(path("M78 236 L72 282 L104 282 L104 236 Z", "#7d6650") + path("M136 236 L136 282 L168 282 L162 236 Z", "#7d6650"))
    o.append(path("M40 150 L64 136 L74 214 L50 230 L34 206 Z", "#8f7760") + path("M200 150 L176 136 L166 214 L190 230 L206 206 Z", "#8f7760"))
    o.append(path("M66 110 L96 82 L150 80 L178 112 L182 230 L150 252 L92 252 L60 228 Z", "#a88a6c"))
    o.append(path("M92 184 L112 200 L104 222 M150 176 L138 196", "none", stroke="#6d5a48", sw=3))
    o.append(path("M70 118 Q100 96 120 108 Q142 92 176 116 L178 128 Q140 112 120 122 Q100 110 70 132 Z", "#6fb05a", sw=2.5))
    o += face(120, 150, 1.1, "#ff3b3b", grin=False)
    o.append(path("M100 186 L140 186", "none", sw=4))
    return svg("".join(o))


def wisp():
    o = [ellipse(120, 288, 44, 7, "#000000", opacity=0.2)]
    o.append(path("M120 60 Q186 120 176 190 Q172 232 150 250 Q144 236 132 254 Q124 236 112 254 Q100 236 92 252 Q66 232 64 190 Q56 120 120 60 Z", "#3da5ff"))
    o.append(path("M120 86 Q160 128 154 176 Q120 200 86 176 Q80 128 120 86 Z", "#7fd6ff", stroke="none", sw=0, extra='opacity="0.6"'))
    o += face(120, 162, 1.0, "#e8fbff", grin=False)
    o.append(path("M108 194 Q120 186 132 194", "none", sw=3))
    o += [circle(x, y, r, "#7fd6ff", OL, 2) for (x, y, r) in [(54, 120, 7), (190, 96, 6), (196, 214, 8)]]
    return svg("".join(o))


def warden():
    W, H = 300, 340
    o = [ellipse(150, 328, 104, 12, "#000000", opacity=0.3)]
    o.append(limb(118, 262, 112, 312, "#3b3a55", 30) + limb(182, 262, 188, 312, "#3b3a55", 30))
    o.append(path("M90 320 L92 300 L132 300 L136 320 Z M164 320 L168 300 L208 300 L210 320 Z", "#2b2a40"))
    # spear
    o.append(limb(250, 60, 236, 300, "#5a5878", 9))
    o.append(path("M250 20 L264 66 L250 60 L238 70 Z", "#ffd23f"))
    o.append(path("M244 80 L232 104 L246 102 L236 128", "none", stroke="#ffd23f", sw=4))
    o.append(limb(70, 160, 54, 250, "#4a4970", 30) + limb(230, 160, 244, 236, "#4a4970", 30))
    o.append(circle(52, 256, 18, "#6d6b90") + circle(244, 240, 18, "#6d6b90"))
    o.append(path("M76 150 Q150 120 224 150 L216 270 Q150 290 84 270 Z", "#4a4970"))
    o.append(path("M110 170 L150 230 L190 170", "none", stroke="#ffd23f", sw=5))
    o.append(circle(150, 200, 14, "#ffd23f") + circle(150, 200, 6, "#fff1b8", "none", 0))
    o.append(path("M44 150 Q50 110 100 124 L104 164 Q70 176 44 166 Z", "#6d6b90") + path("M256 150 Q250 110 200 124 L196 164 Q230 176 256 166 Z", "#6d6b90"))
    o.append(path("M108 84 Q108 46 150 44 Q192 46 192 84 L190 130 Q150 146 110 130 Z", "#6d6b90"))
    o.append(path("M118 96 L182 96 L178 112 L122 112 Z", "#1a1930"))
    o.append(ellipse(134, 104, 8, 4, "#ffd23f") + ellipse(166, 104, 8, 4, "#ffd23f"))
    o.append(path("M150 44 L140 10 L156 30 L162 4 L166 44", "#ffd23f", sw=3))
    return svg("".join(o), W, H)


CHARACTERS = {
    "kael": lambda: kael("base"), "kael_a": lambda: kael("A"), "kael_b": lambda: kael("B"),
    "mira": lambda: mira("base"), "mira_a": lambda: mira("A"), "mira_b": lambda: mira("B"),
    "brask": lambda: brask("base"), "brask_a": lambda: brask("A"), "brask_b": lambda: brask("B"),
    "zephy": lambda: zephy("base"), "zephy_a": lambda: zephy("A"), "zephy_b": lambda: zephy("B"),
    "imp": imp, "grunt": grunt, "wisp": wisp, "warden": warden,
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn in CHARACTERS.items():
        with open(os.path.join(OUT, name + ".svg"), "w") as f:
            f.write(fn())
    print("wrote", len(CHARACTERS), "svgs to", OUT)

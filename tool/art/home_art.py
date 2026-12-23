#!/usr/bin/env python3
"""The bright, glossy art of the home screen. Usage: python3 tool/art/home_art.py [name ...]

Unlike the rest of the game this has no pencil line: saturated gradients, soft highlights, coloured outlines.
"""
import math
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from sheep_art import POSES
from sketch import bumpy, cloud, ell, mix, new_rng, path, render

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/images/home'
FONT = ROOT / 'assets/fonts/Grandstander.ttf'

BROWN = '#7A3E1D'
GREENS = ['#1E8F2A', '#2FAE2B', '#4CC52C', '#76DB34', '#A4EE46']
PETALS = ['#FF6FA5', '#FFD02E', '#B57BFF', '#FFFFFF', '#FF8FB8']


# ---------------------------------------------------------------- pieces
def radial(name, light, base, deep, cx=.36, cy=.28):
    return (f'<radialGradient id="{name}" cx="{cx}" cy="{cy}" r=".8"><stop offset="0" stop-color="{light}"/>'
            f'<stop offset=".5" stop-color="{base}"/><stop offset="1" stop-color="{deep}"/></radialGradient>')


def linear(name, *stops):
    n = len(stops) - 1
    return (f'<linearGradient id="{name}" x1="0" y1="0" x2="0" y2="1">'
            + ''.join(f'<stop offset="{i / n:.3f}" stop-color="{c}"/>' for i, c in enumerate(stops)) + '</linearGradient>')


def at(x, y, s, body, rot=0):
    return f'<g transform="translate({x:.1f} {y:.1f}) rotate({rot}) scale({s:.3f})">{body}</g>'


def leaf(x, y, ang, s, fill, ink='#176B25', wide=.46):
    d = f'M0,0Q{s * .4:.1f},{-s * wide:.1f} {s:.1f},0Q{s * .4:.1f},{s * wide:.1f} 0,0Z'
    lit = f'M{s * .08:.1f},{-s * .02:.1f}Q{s * .42:.1f},{-s * wide * .78:.1f} {s * .9:.1f},{-s * .02:.1f}Z'
    return at(x, y, 1, path(d, fill, ink, min(5, max(1.2, s * .045))) + path(lit, mix(fill, '#F4FF9A', .45), op=.75), round(ang))


def bloom(x, y, r, petal, rot=0, n=5):
    white = petal == '#FFFFFF'
    ink = '#D98AA8' if white else mix(petal, '#8A1F4A' if petal != '#FFD02E' else '#B35A00', .5)
    s = ''
    for i in range(n):
        a = math.radians(rot) + 2 * math.pi * i / n
        px, py, deg = x + r * .58 * math.cos(a), y + r * .58 * math.sin(a), round(math.degrees(a))
        s += ell(px, py, r * .48, r * .42, petal, ink, r * .09, rot=deg)
        s += ell(px + r * .12 * math.cos(a), py + r * .12 * math.sin(a) - r * .06, r * .24, r * .17, '#FFFFFF', op=.38, rot=deg)
    core = '#FF9A1F' if petal == '#FFD02E' else '#FFD21F'
    return s + ell(x, y, r * .3, r * .3, core, '#C96A00', r * .08) + ell(x - r * .08, y - r * .09, r * .1, r * .08, '#FFF6B8')


def tuft(x, y, s, rng):
    out = ''
    for a, k in [(-150, .7), (-30, .7), (-120, .95), (-60, .95), (-90, 1.15)]:
        out += leaf(x, y, a + rng.uniform(-6, 6), s * k, rng.choice(GREENS[2:]), '#3FA520')
    return out


def bush(rng, box, inside, count, size, pool=GREENS):
    """Leaves layered dark to light, as sun falls on a bush."""
    x0, y0, x1, y1 = box
    spots = [(rng.uniform(x0, x1), rng.uniform(y0, y1)) for _ in range(count * 3)]
    spots = [p for p in spots if inside(*p)][:count]
    return ''.join(leaf(x, y, rng.uniform(-170, -10), rng.uniform(*size),
                        pool[min(len(pool) - 1, int(i / len(spots) * len(pool) + rng.uniform(-.7, .7)) if i else 0)])
                   for i, (x, y) in enumerate(spots))


def rock(x, y, s):
    d = 'M-70,34Q-82,-4 -48,-26Q-16,-56 24,-42Q66,-30 78,8Q86,34 70,36Z'
    return at(x, y, s, '<linearGradient id="rock" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E3E1EC"/>'
              '<stop offset="1" stop-color="#8E8AA3"/></linearGradient>' + ell(4, 36, 84, 10, '#1F7A1B', op=.35)
              + path(d, 'url(#rock)', '#6B667F', 4) + path('M-46,-14Q-14,-42 22,-32Q0,-14 -36,-2Z', '#FFFFFF', op=.5)
              + path('M30,-6l14,12l-4,12', stroke='#6B667F', sw=3, op=.6))


# ---------------------------------------------------------------- sheep
WOOL = {  # light, base, deep, outline
    'pink': ('#FFB3D4', '#FF5C9E', '#E92C7B', '#A3124F'), 'purple': ('#CFA0FF', '#9C4DF5', '#6E22CF', '#430F8C'),
    'yellow': ('#FFF08A', '#FFCB14', '#F79A00', '#A85A00'), 'cyan': ('#9CEBFF', '#18BDF8', '#0089DB', '#045490'),
    'white': ('#FFFFFF', '#FAF8FF', '#CFCBE2', '#7C7596'),
}
FACE, FACE_INK = '#FFE3C4', '#8A4A2A'


def clip(color, x, y):
    if color == 'white':
        return bloom(x, y, 21, '#FF8FB8', 12, 6)
    star = 'M' + 'L'.join(f'{x + r * math.sin(i * math.pi / 5):.1f},{y - r * math.cos(i * math.pi / 5):.1f}'
                          for i, r in enumerate([19, 9] * 5)) + 'Z'
    d, fill, ink = {
        'pink': (f'M{x},{y + 16}C{x - 29},{y - 4} {x - 13},{y - 24} {x},{y - 8}C{x + 13},{y - 24} {x + 29},{y - 4} {x},{y + 16}Z', '#FF1F4F', '#8F0A2C'),
        'yellow': (star, '#FF9500', '#944200'),
        'purple': (f'M{x + 5},{y - 19}A19,19 0 1 0 {x + 17},{y + 10}A16,16 0 0 1 {x + 5},{y - 19}Z', '#FFD91F', '#8F5200'),
        'cyan': (f'M{x},{y - 21}C{x + 9},{y - 6} {x + 15},{y} {x + 14},{y + 7}A14,13 0 0 1 {x - 14},{y + 7}C{x - 15},{y} {x - 9},{y - 6} {x},{y - 21}Z', '#1667F2', '#06307F'),
    }[color]
    return path(d, fill, ink, 3) + ell(x - 6, y - 2, 3, 4.4, '#FFFFFF', op=.85, rot=20)


def ring(cx, cy, rx, ry, n, r, phase=-math.pi / 2):
    return [(cx + rx * math.cos(phase + 2 * math.pi * i / n), cy + ry * math.sin(phase + 2 * math.pi * i / n), r) for i in range(n)]


def fleece(puffs, ink, sw=4):
    puffs = sorted(puffs, key=lambda p: -p[1])
    out = ''.join(ell(x, y, r + sw, r + sw, ink) for x, y, r in puffs)
    return out + ''.join(ell(x, y, r, r, 'url(#puff)') + ell(x - r * .3, y - r * .5, r * .34, r * .17, '#FFFFFF', op=.5, rot=-24)
                         for x, y, r in puffs)


def head(look, eyes, mouth, ears):
    """Ears and face, as (gradients, drawing)."""
    cx, cy, dx = 144, 148, look * 8
    s = ''
    for side in (-1, 1):
        ex, ey = cx + side * 42, cy - 12
        d = f'M{ex},{ey - 12}C{ex + side * 26},{ey - 24} {ex + side * 50},{ey + 2} {ex + side * 41},{ey + 24}C{ex + side * 26},{ey + 32} {ex + side * 6},{ey + 22} {ex},{ey + 12}Z'
        inner = f'M{ex + side * 9},{ey - 2}C{ex + side * 24},{ey - 10} {ex + side * 38},{ey + 6} {ex + side * 33},{ey + 18}C{ex + side * 21},{ey + 19} {ex + side * 11},{ey + 11} {ex + side * 9},{ey - 2}Z'
        s += f'<g transform="rotate({side * ears} {ex} {ey})">{path(d, FACE, FACE_INK, 3.4)}{path(inner, "#FF9EA6")}</g>'
    head = f'M{cx},{cy - 46}C{cx + 38},{cy - 46} {cx + 54},{cy - 18} {cx + 50},{cy + 10}C{cx + 45},{cy + 37} {cx + 23},{cy + 47} {cx},{cy + 47}C{cx - 23},{cy + 47} {cx - 45},{cy + 37} {cx - 50},{cy + 10}C{cx - 54},{cy - 18} {cx - 38},{cy - 46} {cx},{cy - 46}Z'
    s += path(head, 'url(#face)', FACE_INK, 3.6)
    dark = '#33150D'
    for side in (-1, 1):
        s += ell(cx + dx + side * 34, cy + 17, 13, 9, 'url(#blush)')
        x, y = cx + dx + side * 22, cy - 1
        if eyes in ('open', 'wide'):
            s += ell(x, y, 12, 15, dark) + ell(x, y + 7, 7.5, 5.5, '#8A3F1E', op=.8)
            s += ell(x + look * 3 - 3.5, y - 5.5, 5, 5.8, '#FFFFFF') + ell(x + look * 3 + 4.5, y + 5, 2.6, 2.8, '#FFFFFF')
            s += path(f'M{x + side * 9},{y - 11}l{side * 7},-6M{x + side * 12},{y - 5}l{side * 7},-3', stroke=dark, sw=2.8)
        elif eyes == 'happy':
            s += path(f'M{x - 12},{y + 5}Q{x},{y - 14} {x + 12},{y + 5}', stroke=dark, sw=5)
        else:
            s += path(f'M{x - 12},{y + 1}Q{x},{y + 11} {x + 12},{y + 1}M{x + side * 10},{y + 4}l{side * 6},4', stroke=dark, sw=4.4)
    nx, ny = cx + dx * 1.15, cy + 16
    s += path(f'M{nx - 9},{ny - 3}Q{nx},{ny - 9} {nx + 9},{ny - 3}Q{nx + 5},{ny + 6} {nx},{ny + 7}Q{nx - 5},{ny + 6} {nx - 9},{ny - 3}Z', '#FF5F7C', '#8F2338', 2.2)
    m = ny + 8
    if mouth == 'open':
        s += path(f'M{nx - 12},{m + 2}Q{nx},{m + 7} {nx + 12},{m + 2}Q{nx + 8},{m + 18} {nx},{m + 18}Q{nx - 8},{m + 18} {nx - 12},{m + 2}Z', '#C4203F', FACE_INK, 2.6) + ell(nx, m + 14, 5, 3, '#FF8F9F')
    elif mouth == 'o':
        s += ell(nx, m + 9, 6, 7.5, '#C4203F', FACE_INK, 2.6)
    else:
        s += path(f'M{nx},{m - 1}v4M{nx - 12},{m + 2}Q{nx - 6},{m + 10} {nx},{m + 3}Q{nx + 6},{m + 10} {nx + 12},{m + 2}', stroke=FACE_INK, sw=3)
    defs = (radial('face', '#FFF6E6', FACE, '#FFCB9E', .45, .35)
            + '<radialGradient id="blush"><stop offset="0" stop-color="#FF5F7F" stop-opacity=".75"/><stop offset="1" stop-color="#FF5F7F" stop-opacity="0"/></radialGradient>')
    return defs, s


def sheep(color, look=0, eyes='open', mouth='smile', legs='stand', ears=0, sx=1.0, sy=1.0, zzz=False, sparkle=False):
    light, base, deep, ink = WOOL[color]
    s = ''
    for x, y, lean in [(98, 198, -14), (190, 198, 14), (124, 204, -6), (164, 204, 6)]:
        n, lean = (34, lean) if legs == 'fly' else (40, 0)
        s += path(f'M{x - 11},{y}L{x + lean - 11},{y + n}Q{x + lean},{y + n + 4} {x + lean + 11},{y + n}L{x + 11},{y}Z', 'url(#leg)', FACE_INK, 3)
        s += path(f'M{x + lean - 12},{y + n - 13}h24l1,13q-1,4 -5,4h-16q-4,0 -5,-4Z', '#7A3B1E', '#4A1E0C', 3)
        s += path(f'M{x + lean - 7},{y + n - 8}h8', stroke='#B8714A', sw=3)
    body = ring(144, 134, 72, 56, 13, 24)
    s += fleece(body, ink) + ell(144, 134, 78, 60, 'url(#puff)')
    s += ''.join(ell(x, y, r, r, 'url(#puff)') for x, y, r in sorted(ring(144, 136, 56, 42, 10, 21), key=lambda p: -p[1]))

    face_defs, face = head(look, eyes, mouth, ears)
    s += face
    s += fleece([(108, 96, 16), (180, 96, 16), (126, 98, 18), (162, 98, 18), (144, 100, 18), (122, 80, 20), (166, 80, 20), (144, 76, 22)], mix(base, ink, .55), 2.6)
    s += clip(color, 186, 88)
    defs = (radial('puff', light, base, deep) + linear('leg', '#E9B68C', FACE) + face_defs)
    out = defs + f'<g transform="translate(144 246) scale({sx} {sy}) translate(-144 -246)">{s}</g>'
    if zzz:
        d = 'M220,44h20l-20,22h20M250,12h17l-17,18h17'
        out += path(d, stroke='#FFFFFF', sw=12) + path(d, stroke='#1463F3', sw=6)
    if sparkle:
        out += ''.join(path(f'M{x},{y - 14}Q{x},{y} {x + 14},{y}Q{x},{y} {x},{y + 14}Q{x},{y} {x - 14},{y}Q{x},{y} {x},{y - 14}Z', '#FFF04A', '#F79A00', 2) for x, y in [(34, 48), (254, 42), (266, 92)])
    return out


# Only what the home flock does; the other frames of the sheet stay empty.
USED = {0, 1, 2, 3, 11, 12}


def sheet(color):
    w, h = 360, 320
    img = Image.new('RGBA', (w * 4, h * 4))
    for i in USED:
        body = sheep(color, **POSES[i])
        img.paste(render(f'<g transform="scale(1.25)">{body}</g>', w, h), (w * (i % 4), h * (i // 4)))
    return img


# ---------------------------------------------------------------- scenery
def side_tree(x, y, s, rng, flip=1):
    t = path('M-34,0Q-14,-60 -20,-130L-60,-190L-40,-200L-4,-156L10,-220L32,-214L22,-140Q18,-60 44,0Q10,-14 0,-2Q-14,-14 -34,0Z', 'url(#bark)', '#6B3312', 5)
    t += path('M-8,-20Q2,-70 -4,-120M12,-30Q8,-60 10,-90', stroke='#7A3E1D', sw=4, op=.6)
    crown = [(-90, -230, 74), (80, -240, 78), (0, -310, 96), (-50, -290, 80), (60, -310, 74), (0, -220, 70)]
    t += ''.join(ell(a, b, r + 5, r + 5, '#177A24') for a, b, r in crown) + ''.join(ell(a, b, r, r, 'url(#crown)') for a, b, r in crown)
    t += bush(rng, (-160, -400, 160, -160), lambda a, b: any((a - p) ** 2 + (b - q) ** 2 < (r * .92) ** 2 for p, q, r in crown), 190, (24, 40))
    return f'<g transform="translate({x} {y}) scale({s * flip} {s})">{t}</g>'


def cloud_puff(x, y, s):
    puffs = [(-88, 8, 30), (-52, -14, 42), (0, -34, 54), (50, -12, 42), (88, 8, 28)]
    base = '<rect x="-112" y="0" width="224" height="38" rx="19" fill="url(#cloud)"/>'
    return at(x, y, s, base + ''.join(ell(a, b, r, r, 'url(#cloud)') for a, b, r in puffs) + ell(-14, -56, 26, 13, '#FFFFFF', rot=-16))


def garden(w, h, horizon, posts, seed=3):
    """`posts` are where the title sign stands; their tops hide behind it."""
    rng = new_rng(seed)
    s = (linear('sky', '#0C8DFF', '#3DB8FF', '#A6EBFF') + linear('lawn', '#B4F03A', '#7CDD22', '#4CC414', '#38AE10')
         + linear('cloud', '#FFFFFF', '#FFFFFF', '#CBEBFF') + linear('wood', '#F2A85C', '#C8712E') + linear('bark', '#C47A42', '#8F4A1E')
         + radial('crown', '#A4EE46', '#45BF2B', '#1E8F2A') + radial('far', '#6FD98A', '#33B56B', '#1F9A60') + radial('sun', '#FFF58A', '#FFD91A', '#FFA800')
         + '<radialGradient id="glow"><stop offset=".3" stop-color="#FFF7A0" stop-opacity=".95"/><stop offset="1" stop-color="#FFF7A0" stop-opacity="0"/></radialGradient>')
    s += f'<rect width="{w}" height="{horizon + 40}" fill="url(#sky)"/>'
    sx, sy = w * .85, horizon * .24
    s += ell(sx, sy, 220, 220, 'url(#glow)')
    s += ''.join(path('M-10,-92L-22,-190L22,-190L10,-92Z', '#FFF7A0', op=.4).replace('<path', f'<path transform="translate({sx:.0f} {sy:.0f}) rotate({a})"') for a in range(0, 360, 30))
    s += ell(sx, sy, 78, 78, 'url(#sun)', '#FFB300', 4) + ell(sx - 26, sy - 34, 22, 13, '#FFFFFF', op=.7, rot=-35)
    for cx, cy, k in [(.18, .24, 1.05), (.58, .25, .8), (.03, .56, .8), (.99, .5, .75)] + ([(.38, .16, .9)] if w > h else []):
        s += cloud_puff(cx * w, cy * horizon, k)
    for x in range(-20, w + 80, 74):  # distant trees
        r = rng.uniform(52, 84)
        s += ell(x, horizon - 50, r, r, 'url(#far)')
    for y in (horizon - 92, horizon - 40):  # fence
        s += path(f'M-10,{y}H{w + 10}v20H-10Z', 'url(#wood)', BROWN, 4)
    for x in range(30, w, 124):
        s += path(f'M{x},{horizon - 108}l18,-20l18,20V{horizon + 20}h-36Z', 'url(#wood)', BROWN, 4) + path(f'M{x + 9},{horizon - 100}v90', stroke='#FFD08A', sw=5, op=.8)
    for x in posts:
        s += path(f'M{x - 17},{horizon * .5}h34V{horizon + 30}h-34Z', 'url(#bark)', '#6B3312', 5) + path(f'M{x - 7},{horizon * .51}V{horizon}', stroke='#E8A468', sw=5, op=.7)
    s += f'<rect y="{horizon + 20}" width="{w}" height="{h - horizon}" fill="url(#lawn)"/>'
    for x in (.02, .98) if w < h else (.03, .97):
        s += side_tree(x * w, horizon + 42, 1.0, rng, 1 if x < .5 else -1)
    row = [(x, horizon + 14 + rng.uniform(-8, 8), rng.uniform(38, 52)) for x in range(-10, w + 50, 56)]
    s += ell(w / 2, horizon + 62, w * .56, 16, '#1F8F1B', op=.35)
    s += ''.join(ell(x, y, r + 4, r + 4, '#177A24') for x, y, r in row) + ''.join(ell(x, y, r, r, 'url(#crown)') for x, y, r in row)
    s += bush(rng, (-10, horizon - 36, w + 10, horizon + 56), lambda a, b: any((a - x) ** 2 + (b - y) ** 2 < r * r for x, y, r in row), w // 5, (18, 30))
    s += path(f'M-10,{horizon + 50}H{w + 10}V{horizon + 74}H-10Z', '#8FE32A')
    for _ in range(w * h // 38000):
        y = rng.uniform(horizon + 100, h)
        s += tuft(rng.uniform(w * .05, w * .95), y, 16 + 16 * (y - horizon) / (h - horizon), rng)
    for i in range(int((h - horizon) / 62)):  # flowers hug the edges, away from the sheep and buttons
        side = i % 2
        x, y = rng.uniform(.015, .06) * w, horizon + 90 + i * 62 + rng.uniform(-14, 14)
        x = w - x if side else x
        s += tuft(x, y + 20, 30, rng) + bloom(x, y, rng.uniform(22, 32), PETALS[(i // 2 + side * 2) % 5], rng.uniform(0, 70))
    for x in (.09, .13, .4, .8, .9):
        s += bloom(x * w, horizon + 48 + rng.uniform(-10, 18), rng.uniform(14, 22), rng.choice(PETALS), rng.uniform(0, 70))
    return render(s, w, h, 1).convert('RGB')


def corner():
    """Bottom-left planting; the right one is the same drawing flipped."""
    rng = new_rng(21)
    s = rock(120, 250, 1.35)
    s += path('M66,90Q50,260 76,410', stroke='#1E8F2A', sw=7)
    for i in range(64):
        x = rng.uniform(-10, 320)
        lean = (x - 150) / 6
        s += leaf(x, 408, -90 + lean + rng.uniform(-22, 22), rng.uniform(.55, 1) * (280 - x * .55), GREENS[min(4, i // 14)], wide=.2)
    for x, y, r, c in [(66, 90, 38, 1), (30, 236, 40, 0), (214, 318, 44, 4), (122, 176, 24, 2)]:
        s += bloom(x, y, r, PETALS[c], x)
    return render(s, 380, 400)


def meadow():
    """Flowers and stones at the flock's feet."""
    rng = new_rng(5)
    s = rock(590, 90, 1.0) + rock(500, 126, .5)
    for cx in (110, 330):
        blooms = [(-40, 96, 30), (6, 48, 27), (44, 104, 25)]
        for dx, dy, _ in blooms:
            s += path(f'M{cx + dx},{dy}Q{cx + dx * .8},130 {cx + dx * .3},172', stroke='#1E8F2A', sw=6)
        for i in range(22):
            s += leaf(cx + rng.uniform(-46, 46), 172, rng.uniform(-150, -30), rng.uniform(50, 92), rng.choice(GREENS[1:]), wide=.26)
        for j, (dx, dy, r) in enumerate(blooms):
            s += bloom(cx + dx, dy, r, PETALS[(j + cx // 100) % 5], j * 25)
    return render(s, 720, 180)


# ---------------------------------------------------------------- sign
def font(size, weight):
    f = ImageFont.truetype(str(FONT), size)
    f.set_variation_by_axes([weight])
    return f


def letter_mask(size, text, x, y, px, weight, tilt=0):
    """One word or letter centred on (x, y), at `size`."""
    f = font(px, weight)
    layer = Image.new('L', (px * (len(text) + 1), px * 2))
    ImageDraw.Draw(layer).text((layer.width / 2, layer.height / 2), text, font=f, fill=255, anchor='mm')
    layer = layer.rotate(tilt, Image.BICUBIC)
    out = Image.new('L', size)
    out.paste(layer, (round(x - layer.width / 2), round(y - layer.height / 2)))
    return out


def grow(mask, r):
    """The mask, `r` px fatter all round with a crisp edge."""
    disc = [(x, y) for x in range(-r, r + 1) for y in range(-r, r + 1) if (r - 1) ** 2 <= x * x + y * y <= r * r]
    a = np.asarray(mask)
    out = a.copy()
    for x, y in disc:
        np.maximum(out, np.roll(a, (y, x), (0, 1)), out=out)
    return Image.fromarray(out)


def woolly(mask, light, base, deep, ink, seed):
    """Fills letters with small shaded puffs, inside a thick outline and a drop shadow."""
    w, h = mask.size
    box = mask.getbbox()
    rng = np.random.default_rng(seed)
    step = 25
    gx, gy = np.meshgrid(np.arange(box[0] - step, box[2] + step, step), np.arange(box[1] - step, box[3] + step, step))
    seeds = np.stack([gx.ravel(), gy.ravel()], 1) + rng.uniform(-8, 8, (gx.size, 2))
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    best = np.full((h, w), 1e9, np.float32)
    shade = np.zeros((h, w), np.float32)
    for sx, sy in seeds:
        x0, x1, y0, y1 = (int(max(0, v)) for v in (sx - 40, sx + 40, sy - 40, sy + 40))
        cut = np.s_[y0:y1, x0:x1]
        dx, dy = xx[cut] - sx, yy[cut] - sy
        d = dx * dx + dy * dy
        near = d < best[cut]
        best[cut] = np.where(near, d, best[cut])
        shade[cut] = np.where(near, np.clip(.62 - (dx + dy * 1.5) / 52 - d / 900, 0, 1), shade[cut])
    shade = np.asarray(Image.fromarray((shade * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2)), np.float32) / 255
    # Rounds the whole letter: lit from above, darker along its lower edge.
    m = np.asarray(mask, np.float32) / 255
    soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(11)), np.float32) / 255
    slope = np.roll(soft, -9, 0) - np.roll(soft, 9, 0)
    t = np.clip(shade + slope * .55, 0, 1)[..., None]
    c = [np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], np.float32) for v in (deep, base, light)]
    rgb = np.where(t < .5, c[0] + (c[1] - c[0]) * t * 2, c[1] + (c[2] - c[1]) * (t * 2 - 1))
    fill = Image.fromarray(np.dstack([rgb, m * 255]).clip(0, 255).astype(np.uint8))
    out = Image.new('RGBA', (w, h))
    edge = grow(mask, 10)
    out.paste(Image.new('RGBA', (w, h), ink), (0, 9), edge)
    out.paste(Image.new('RGBA', (w, h), ink), (0, 0), edge)
    out.alpha_composite(fill)
    return out


def sign():
    w, h = 1160, 470
    rng = new_rng(14)
    board = 'M130,74Q580,22 1030,74Q1118,88 1118,250Q1118,408 1030,424Q580,456 130,424Q42,408 42,250Q42,88 130,74Z'
    stitch = 'M138,98Q580,48 1022,98Q1094,110 1094,250Q1094,388 1022,400Q580,430 138,400Q66,388 66,250Q66,110 138,98Z'
    s = linear('board', '#FFFDF2', '#FFF0D2', '#FFDFAE') + linear('ribbon', '#FF9CC4', '#FF5F9F', '#F53D86')
    s += path(board, '#8F4A1E', '#8F4A1E', 12).replace('<path', '<path transform="translate(0 10)"')
    s += path(board, 'url(#board)', '#B5652B', 8) + path(stitch, stroke='#E08A3C', sw=5).replace('<path', '<path stroke-dasharray="20 15"')
    for x, a in [(196, 160), (216, 200), (944, 20), (964, -20)]:  # sprigs beside the ribbon
        s += leaf(x, 356, a, 48, GREENS[2 if a % 40 else 3])
    for side in (-1, 1):  # ribbon tails
        e = 580 + side * 330
        s += path(f'M{e},330L{e + side * 44},338L{e + side * 24},374L{e + side * 48},412L{e - side * 60},410V340Z', '#E92C7B', '#A3124F', 5)
        s += path(f'M{e - side * 60},410L{e - side * 8},384V410Z', '#8F0A44')
    s += path('M250,318Q580,290 910,318V388Q580,360 250,388Z', 'url(#ribbon)', '#A3124F', 5) + path('M264,328Q580,301 896,328', stroke='#FFD3E5', sw=5, op=.9)
    for cx, cy, spread in [(300, 60, 1), (850, 58, 1), (60, 116, .7), (1100, 116, .7)]:
        for a in (165, 195, 215, -35, -15, 15, 140, 40):
            s += leaf(cx, cy, a + rng.uniform(-8, 8), rng.uniform(60, 92) * spread, rng.choice(GREENS[1:4]))
        if spread == 1:
            s += bloom(cx, cy, 34, '#FF8FB8', 18)
    img = render(s, w, h)
    masks = {}
    for word, spots in {'SHEEP': [(150, 206, 218, 7), (263, 198, 184, 3), (366, 195, 180, -3), (458, 193, 180, 3), (552, 191, 190, -4)],
                        'SORT': [(684, 194, 196, 5), (792, 198, 184, -3), (902, 200, 184, 3), (1008, 207, 200, -7)]}.items():
        m = Image.new('L', (w, h))
        for ch, (x, y, px, tilt) in zip(word, spots):
            one = letter_mask((w, h), ch, x, y, px, 900, tilt)
            m = Image.fromarray(np.maximum(np.asarray(m), np.asarray(one)))
        masks[word] = m
    img.alpha_composite(woolly(masks['SHEEP'], '#D49BFF', '#9A3FF0', '#6A17C4', '#3F0B80', 2))
    img.alpha_composite(woolly(masks['SORT'], '#FFF07A', '#FFB908', '#F07F00', '#8F4200', 3))
    text, f = 'A Woolly Garden Puzzle', font(47, 700)
    total = f.getlength(text)
    m = Image.new('L', (w, h))
    for i, ch in enumerate(text):
        x = 580 - total / 2 + f.getlength(text[:i]) + f.getlength(ch) / 2
        k = (x - 580) / 330
        if ch != ' ':
            tile = Image.new('L', (120, 120))
            ImageDraw.Draw(tile).text((60, 78), ch, font=f, fill=255, anchor='ms')
            tile = tile.rotate(-2.6 * k * 1.9, Image.BICUBIC)
            m.paste(255, (round(x - 60), round(340 - 14 * (1 - k * k) + 14 - 60)), tile)
    img.paste(Image.new('RGBA', (w, h), '#7A0538'), (0, 0), m)
    return img


# ---------------------------------------------------------------- icons
def _star():
    d = 'M' + 'L'.join(f'{64 + r * math.sin(i * math.pi / 5):.1f},{68 - r * math.cos(i * math.pi / 5):.1f}' for i, r in enumerate([54, 27] * 5)) + 'Z'
    return radial('i', '#FFF58A', '#FFD014', '#FF9A00') + path(d, 'url(#i)', '#A85A00', 7) + path('M44,58L58,54L64,38', stroke='#FFFFFF', sw=6, op=.8)


def _coin():
    return (radial('i', '#FFF58A', '#FFC914', '#F59300') + ell(64, 64, 56, 56, 'url(#i)', '#A85A00', 6) + ell(64, 64, 43, 43, '#FFB800', '#D98200', 4)
            + ''.join(ell(64 + 17 * math.cos(a), 64 + 17 * math.sin(a), 13, 12, '#FFF9D0', '#D98200', 2.5) for a in (k * 1.2566 - 1.57 for k in range(5)))
            + ell(64, 64, 9, 9, '#FF9500'))


def _gear():
    teeth = ''.join(f'<path transform="rotate({a} 64 64)" d="M50,32L54,8h20L78,32Z" fill="#C46A30" stroke="#6B2E0E" stroke-width="6" stroke-linejoin="round"/>' for a in range(0, 360, 45))
    return radial('i', '#F2A56A', '#C46A30', '#9A4A1A') + teeth + ell(64, 64, 40, 40, 'url(#i)', '#6B2E0E', 6) + ell(64, 64, 34, 34, '#C46A30') + ell(64, 64, 16, 16, '#FFF6E0', '#6B2E0E', 6)


def _map():
    return (path('M12,30L46,16L82,30L116,16V98L82,112L46,98L12,112Z', '#FFF3D0', '#6B2E0E', 6) + path('M46,18L82,32V110L46,96Z', '#FFDC9A')
            + path('M46,18V96M82,32V110', stroke='#6B2E0E', sw=4) + path('M24,84q14,-22 34,-12t40,-26', stroke='#2FBF2B', sw=7))


def _flower():
    return path('M64,116V66', stroke='#1E8F2A', sw=9) + leaf(64, 112, -28, 48, '#4CC52C') + leaf(64, 112, 208, 48, '#4CC52C') + bloom(64, 44, 42, '#FFFFFF', -18)


def _play():
    return linear('i', '#FFFFFF', '#E9FFD8') + path('M40,20Q32,16 32,26V102Q32,112 41,107L104,71Q112,64 104,57Z', 'url(#i)', '#0C5E10', 8)


def _sprig():
    return leaf(60, 100, -100, 82, '#A4EE46', '#2A9A1C') + leaf(60, 100, -30, 58, '#A4EE46', '#2A9A1C') + leaf(60, 100, -165, 50, '#A4EE46', '#2A9A1C')


ART = {f'sheep/{c}': (lambda c=c: sheet(c)) for c in WOOL} | {
    'garden_portrait': lambda: garden(1080, 2340, 790, (290, 450, 630, 790)), 'garden_landscape': lambda: garden(2160, 1200, 500, (394, 514, 674, 794), 5),
    'corner': corner, 'meadow': meadow, 'sign': sign,
} | {f'icon_{k}': (lambda d=d: render(d(), 128, 128)) for k, d in
     dict(star=_star, coin=_coin, settings=_gear, map=_map, garden=_flower, play=_play, sprig=_sprig).items()}


def draw(name):
    file = OUT / f'{name}.webp'
    file.parent.mkdir(parents=True, exist_ok=True)
    ART[name]().save(file, quality=88, method=4)
    return name


if __name__ == '__main__':
    with ThreadPoolExecutor(4) as pool:
        for done in pool.map(draw, sys.argv[1:] or ART):
            print('drew', done)

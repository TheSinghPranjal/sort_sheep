#!/usr/bin/env python3
"""The bright, glossy art of the level map, the garden shop and the cards. Usage: python3 tool/art/world_art.py [name ...]

Shares its pieces with home_art.py and game_art.py. Decoration sizes are what garden_controller.dart expects.
"""
import math
import os
import sys
from concurrent.futures import ThreadPoolExecutor

from game_art import FLOWERS, HEDGE, INK, OUT, PETALS, TREE, _ball, _bush, _cloud, _line, _tree
from home_art import at, bloom, leaf, linear, radial, rock
from sketch import ell, new_rng, path, render

WOOD = linear('wood', '#FFD08A', '#F0A04E', '#CC7430')
STONE = linear('stone', '#FFF6E2', '#EBD3AC', '#C9A06E')


def _crown():
    return radial('crown', '#A9EA48', '#5CC425', '#2E9A1B', .4, .3) + linear('bark', '#B9682F', '#8F4A1E')


def _plank(d):
    return path(d, 'url(#wood)', INK, 5)


# ---------------------------------------------------------------- decorations
def flower_bed():
    rng = new_rng(4)
    s = linear('soil', '#A85F30', '#6B3312') + ell(210, 284, 196, 18, '#2E7A08', op=.35)
    s += path('M22,226Q210,180 398,226Q410,288 210,294Q10,288 22,226Z', 'url(#soil)', INK, 5)
    s += path('M50,250Q210,284 370,250', stroke='#D08A52', sw=5, op=.6)
    blooms = ''
    for i in range(11):
        x, y = 48 + i * 32.4, 234 + 8 * math.sin(i * 2)
        top = y - 92 - i % 3 * 34
        s += path(f'M{x},{y}Q{x + 6},{(y + top) / 2} {x},{top}', stroke='#1E8F2A', sw=7)
        s += leaf(x, y - 8, -40, 48, TREE[1 + i % 3]) + leaf(x, y - 14, 220, 46, TREE[1 + (i + 1) % 3])
        blooms += bloom(x, top, rng.uniform(27, 33), PETALS[i % 5], i * 17)
    return render(s + blooms, 420, 310)


def tree():
    apples = ''.join(ell(x, y, 11, 11, 'url(#apple)', '#8F0A2C', 2) + ell(x - 4, y - 4, 3, 2.4, '#FFFFFF', op=.85)
                     for x, y in [(-34, -98), (6, -86), (38, -112), (-14, -132), (24, -152), (-38, -146)])
    s = _crown() + radial('apple', '#FF9A8A', '#F2353A', '#BE1428') + ell(160, 386, 70, 10, '#2E7A08', op=.35)
    return render(s + _tree(160, 380, 1.95, new_rng(8)) + at(160, 380, 1.95, apples), 320, 400)


def fence():
    s = WOOD + ell(210, 200, 204, 8, '#2E7A08', op=.35)
    for y in (76, 138):
        s += path(f'M6,{y}H414V{y + 20}H6Z', '#D98A40', INK, 4.5)
    for i in range(6):
        x = 12 + i * 71
        s += _plank(f'M{x},50L{x + 20},24L{x + 41},50V200H{x}Z') + path(f'M{x + 10},58V188', stroke='#FFEBC2', sw=6, op=.85)
        for y in (86, 148):
            s += ell(x + 24, y, 3.4, 3.4, INK)
    return render(s, 420, 210)


def garden_path():
    s = STONE
    for i, (x, y) in enumerate([(210, 24), (160, 62), (228, 92), (164, 140), (250, 172), (170, 226), (276, 254), (176, 322), (300, 350)]):
        k = .5 + i * .085
        a, b, t = 64 * k, 31 * k, (.5, -.35, .2)[i % 3]  # a flat stone, never quite round
        d = f'M{-a},{b * t:.1f}C{-a},{-b * .9:.1f} {-a * .5:.1f},{-b:.1f} {a * .1:.1f},{-b:.1f}C{a * .7:.1f},{-b:.1f} {a},{-b * .6:.1f} {a},{-b * t * .4:.1f}C{a},{b * .8:.1f} {a * .5:.1f},{b:.1f} 0,{b:.1f}C{-a * .6:.1f},{b:.1f} {-a},{b * .9:.1f} {-a},{b * t:.1f}Z'
        s += at(x, y + 7 * k, 1, path(d, '#2E7A08', op=.4)) + at(x, y, 1, path(d, 'url(#stone)', '#8A5A30', 4)
                                                                 + ell(-16 * k, -12 * k, 24 * k, 7 * k, '#FFFFFF', op=.7, rot=-8))
    return render(s, 420, 400)


def pond():
    s = (radial('water', '#B8F4FF', '#3CC3FA', '#0A86DE', .4, .3) + radial('pebble', '#FFFFFF', '#CFCDDD', '#8E8AA3')
         + ell(210, 150, 204, 112, '#2E7A08', op=.35) + ell(210, 138, 180, 96, 'url(#water)', '#0768B4', 5))
    s += path('M96,112q30,-16 62,0M212,168q36,-16 72,0M120,184q24,-12 50,0', stroke='#FFFFFF', sw=6, op=.85)
    for i in range(18):
        a = i / 18 * 2 * math.pi - .6
        s += ell(210 + 182 * math.cos(a), 138 + 98 * math.sin(a), 29, 21, 'url(#pebble)', '#6B667F', 4)
    s += path('M262,130a40,21 0 1 1 -12,-15l14,9Z', '#4CC52C', '#176B25', 4) + bloom(272, 106, 25, '#FF7FAE', 12, 6)
    return render(s, 420, 270)


def bird_house():
    s = WOOD + linear('roof', '#FF8A7A', '#E5262E') + linear('wall', '#FFF3C8', '#FFC94A') + ell(100, 390, 44, 8, '#2E7A08', op=.35)
    s += _plank('M89,180H111V390H89Z') + path('M96,200V376', stroke='#FFEBC2', sw=4, op=.8)
    s += path('M42,88H158L150,192H50Z', 'url(#wall)', INK, 5) + path('M100,10L188,92L168,110L100,46L32,110L12,92Z', 'url(#roof)', INK, 5)
    s += path('M100,22L30,88', stroke='#FFD0C4', sw=5, op=.8)
    s += ell(100, 126, 24, 24, '#5A2413', INK, 4) + _plank('M84,166H116V176H84Z')
    s += ell(100, 132, 16, 17, '#38BDF8', '#045490', 3) + ell(100, 139, 9, 8, '#E2F8FF')
    s += ''.join(ell(x, 127, 3.4, 4, '#33150D') + ell(x - 1, 125.6, 1.3, 1.3, '#FFFFFF') for x in (94, 106)) + path('M96,132h8l-4,6Z', '#FFB300', '#A85A00', 1.6)
    for y, a in [(250, -30), (290, 210), (330, -30)]:
        s += leaf(100, y, a, 34, TREE[2])
    return render(s + bloom(54, 188, 18, '#FF7FAE', 9) + bloom(146, 188, 18, '#FFFFFF', 30), 200, 400)


def bench():
    s = WOOD + ell(203, 250, 190, 9, '#2E7A08', op=.35)
    for x in (44, 338):
        s += path(f'M{x},34h24v214h-24Z', '#B9682F', INK, 5)
    for y in (42, 86):
        s += _plank(f'M22,{y}H384Q392,{y + 15} 384,{y + 30}H22Q14,{y + 15} 22,{y}Z') + path(f'M34,{y + 9}H300', stroke='#FFEBC2', sw=5, op=.85)
    s += _plank('M12,142H394Q404,160 394,178H12Q2,160 12,142Z') + path('M26,152H330', stroke='#FFEBC2', sw=6, op=.9)
    return render(s + ''.join(ell(x, y, 4, 4, INK) for x in (56, 350) for y in (57, 101)), 406, 260)


BUTTERFLIES = {'pink': ('#FFB3D4', '#FF5C9E', '#E92C7B', '#A3124F'), 'yellow': ('#FFF08A', '#FFCB14', '#F79A00', '#A85A00'),
               'purple': ('#CFA0FF', '#9C4DF5', '#6E22CF', '#430F8C'), 'orange': ('#FFD08A', '#FF9A1F', '#EA6500', '#8F3A00'),
               'blue': ('#9CEBFF', '#18BDF8', '#0089DB', '#045490')}


def butterfly(color):
    light, base, deep, ink = BUTTERFLIES[color]
    s = radial(color, light, base, deep)
    for flip in (1, -1):
        wing = path('M48,50C64,10 94,10 90,38C88,56 66,58 48,52Z', f'url(#{color})', ink, 3.4) + path('M48,53C68,56 80,72 68,82C56,90 48,70 48,53Z', f'url(#{color})', ink, 3.4)
        s += f'<g transform="translate(48 0) scale({flip} 1) translate(-48 0)">{wing}{ell(74, 33, 8, 6.5, "#FFFFFF", op=.8, rot=-20)}{ell(64, 70, 4.5, 4.5, "#FFFFFF", op=.7)}</g>'
    return s + path('M48,36q-4,-14 -12,-17M48,36q4,-14 12,-17', stroke=INK, sw=3) + ell(48, 53, 4.8, 18, '#7A3B1E', INK, 2)


def butterflies():
    return render(''.join(f'<g transform="translate({x},{y}) rotate({a}) scale({k})">{butterfly(c)}</g>'
                          for x, y, a, k, c in [(14, 88, -14, 1.3, 'pink'), (156, 6, 16, 1.05, 'yellow'), (186, 142, 8, .95, 'purple')]), 300, 250)


# ---------------------------------------------------------------- level map
def lawn(w=1120, h=1248):
    """Grass that repeats in both directions; everything on it stays clear of the edges or is drawn on both sides."""
    rng = new_rng(17)
    s = ('<radialGradient id="light"><stop offset="0" stop-color="#E4FF6B" stop-opacity=".55"/><stop offset="1" stop-color="#E4FF6B" stop-opacity="0"/></radialGradient>'
         '<radialGradient id="shade"><stop offset="0" stop-color="#8CCB1C" stop-opacity=".5"/><stop offset="1" stop-color="#8CCB1C" stop-opacity="0"/></radialGradient>')
    s += f'<rect width="{w}" height="{h}" fill="#B4E22F"/>'

    def wrapped(draw, x, y, reach):
        return ''.join(draw(x + dx, y + dy) for dx in (-w, 0, w) for dy in (-h, 0, h)
                       if -reach < x + dx < w + reach and -reach < y + dy < h + reach)
    for i in range(26):
        rx, ry, fill = rng.uniform(150, 300), rng.uniform(40, 90), 'url(#light)' if i % 2 else 'url(#shade)'
        s += wrapped(lambda x, y: ell(x, y, rx, ry, fill), rng.uniform(0, w), rng.uniform(0, h), 300)
    for _ in range(120):
        k = rng.uniform(.9, 1.5)
        s += wrapped(lambda x, y: path(f'M{x:.0f},{y:.0f}l{-7 * k:.1f},{-9 * k:.1f}M{x + 4:.0f},{y:.0f}l{k:.1f},{-15 * k:.1f}M{x + 8:.0f},{y:.0f}l{8 * k:.1f},{-9 * k:.1f}', stroke='#74BE14', sw=3.4),
                     rng.uniform(0, w), rng.uniform(0, h), 30)
    for i in range(34):
        r, rot, c = rng.uniform(12, 19), rng.uniform(0, 70), FLOWERS[i % 4]
        s += wrapped(lambda x, y: bloom(x, y, r, c, rot), rng.uniform(0, w), rng.uniform(0, h), 40)
    return render(s, w, h, 1).convert('RGB')


def map_top(w=2160, h=400):
    """Sky, trees and a hedge along the top of the map; the levels scroll out from under the hedge."""
    rng = new_rng(6)
    s = (linear('sky', '#0580F5', '#0A9DFD', '#4FD0FE', '#B4F2FF') + _crown() + linear('near', '#C3EC5A', '#8FD440')
         + '<linearGradient id="cloud" gradientUnits="userSpaceOnUse" x1="0" y1="-56" x2="0" y2="26"><stop offset=".3" stop-color="#FFFFFF"/><stop offset="1" stop-color="#C4E6FF"/></linearGradient>'
         + _bush([HEDGE[1], *TREE[:4]]))
    s += f'<rect width="{w}" height="340" fill="url(#sky)"/>'
    for x, y, k in [(190, 90, 1), (620, 70, .8), (930, 120, .9), (1290, 80, 1), (1700, 110, .85), (2040, 70, 1)]:
        s += _cloud(x, y, k)
    pts = ' '.join(f'L{x},{262 - 22 * math.sin(x / 190):.0f}' for x in range(0, w + 41, 40))
    s += path(f'M-20,345L-20,262{pts}L{w + 20},345Z', 'url(#near)', '#9AD84A', 3)
    for i, x in enumerate(range(40, w, 148)):
        s += _tree(x + rng.uniform(-22, 22), 322, (.86, .66, .94, .72)[i % 4], rng)
    s += f'<rect y="352" width="{w}" height="34" fill="#3E7A08" opacity=".28"/>'
    s += ''.join(_ball(x, 340 + rng.uniform(-4, 4), rng.uniform(32, 37), rng, [HEDGE[1], *TREE[:4]], '#1E6A12', 3) for x in range(-10, w + 44, 44))
    for i in range(w // 90):
        s += bloom(i * 90 + rng.uniform(10, 70), 342 + rng.uniform(-12, 14), rng.uniform(13, 19), FLOWERS[i % 4], rng.uniform(0, 70))
    return render(s, w, h)


def map_bush():
    """Planting beside the name of each part of the map."""
    rng = new_rng(3)
    s = _bush([HEDGE[1], *TREE[:4]]) + ell(110, 136, 102, 12, '#2E7A08', op=.35) + at(180, 116, .5, rock(0, 0, 1))
    s += ''.join(_ball(x, y, r, rng, [HEDGE[1], *TREE[:4]], '#1E6A12', 4) for x, y, r in [(92, 58, 42), (48, 96, 38), (132, 96, 40), (90, 104, 36)])
    return render(s + bloom(60, 72, 19, '#FF7FAE', 8) + bloom(116, 50, 17, '#FFFFFF', 30) + bloom(128, 106, 19, '#FFC928', 50), 220, 150)


# ---------------------------------------------------------------- icons
STAR = 'M' + 'L'.join(f'{64 + r * math.sin(i * math.pi / 5):.1f},{68 - r * math.cos(i * math.pi / 5):.1f}' for i, r in enumerate([54, 27] * 5)) + 'Z'
SPEAKER = radial('i', '#D6F96A', '#7ED32A', '#3BA412') + path('M12,48h24L64,22v84L36,80H12Z', 'url(#i)', INK, 7)
NOTE = radial('i', '#E3C2FF', '#A95CF7', '#6E22CF') + path('M44,92a18,15 0 1 1 -9,-13V26L102,12V80a18,15 0 1 1 -9,-13V40L44,50Z', 'url(#i)', INK, 7)
PHONE = linear('i', '#8BE6FF', '#1290DE') + path('M44,12h40q9,0 9,9v86q0,9 -9,9H44q-9,0 -9,-9V21q0,-9 9,-9Z', 'url(#i)', INK, 7) + path('M47,28h34v62H47Z', '#E9FBFF') + ell(64, 103, 5, 5, '#FFFFFF')
SLASH = path('M18,110L110,18', stroke='#FFFFFF', sw=24) + path('M18,110L110,18', stroke='#E5262E', sw=13)


def _seal(light, base, deep, ink, mark):
    return radial('i', light, base, deep) + ell(64, 64, 55, 55, '#FFFFFF', ink, 5) + ell(64, 64, 45, 45, 'url(#i)') + path(mark, stroke='#FFFFFF', sw=16)


ICONS = {
    'home': lambda: linear('w', '#FFFDF2', '#FFE0A0') + linear('r', '#FF8A7A', '#E5262E') + path('M26,58V112H102V58L64,24Z', 'url(#w)', INK, 7)
        + path('M52,110V82q12,-15 24,0V110Z', '#C8712E', INK, 5) + path('M64,8L122,62L108,76L64,35L20,76L6,62Z', 'url(#r)', INK, 7),
    'close': lambda: _line('M34,34L94,94M94,34L34,94', 15),
    'lock': lambda: linear('i', '#FFE84A', '#F59300') + path('M40,60V42a24,24 0 0 1 48,0V60', stroke=INK, sw=20) + path('M40,60V42a24,24 0 0 1 48,0V60', stroke='#D9DCE8', sw=8)
        + path('M32,56H96q8,0 8,8V108q0,8 -8,8H32q-8,0 -8,-8V64q0,-8 8,-8Z', 'url(#i)', INK, 7) + ell(64, 80, 8, 8, INK) + path('M64,82v14', stroke=INK, sw=8),
    'star_empty': lambda: linear('i', '#EBD9BC', '#D3B88F') + path(STAR, 'url(#i)', '#A07A50', 7),
    'sound_on': lambda: SPEAKER + _line('M82,46q14,18 0,36M99,32q26,32 0,64', 10), 'sound_off': lambda: SPEAKER + SLASH,
    'music_on': lambda: NOTE, 'music_off': lambda: NOTE + SLASH,
    'haptics_on': lambda: PHONE + _line('M18,42q-12,22 0,44M110,42q12,22 0,44', 9), 'haptics_off': lambda: PHONE + SLASH,
    'check': lambda: _seal('#D6F96A', '#5FD021', '#22A31A', '#0F6A18', 'M40,66L57,84L90,46'),
    'cross': lambda: _seal('#FF9D8E', '#F2353A', '#BE1428', '#8F0A2C', 'M46,46L82,82M82,46L46,82'),
    'hand': lambda: linear('i', '#FFFFFF', '#FFE3C4') + path('M46,14q10,-7 18,6V56q8,-8 15,0q8,-6 14,2q11,-4 14,6V90q0,28 -32,28H62Q50,118 42,104L18,74q0,-15 16,-10L44,72Z', 'url(#i)', INK, 7) + _line('M63,60v12M79,60v12M94,62v10', 5),
}

DECORATIONS = dict(flower_bed=flower_bed, tree=tree, fence=fence, path=garden_path, pond=pond, bird_house=bird_house,
                   butterflies=butterflies, bench=bench)
ART = {f'decorations/{k}': d for k, d in DECORATIONS.items()} \
    | {'effects/butterfly': lambda: render(butterfly('orange'), 96, 96), 'effects/butterfly_blue': lambda: render(butterfly('blue'), 96, 96),
       'game/lawn': lawn, 'game/map_top': map_top, 'game/map_bush': map_bush} \
    | {f'game/icon_{k}': (lambda d=d: render(d(), 128, 128)) for k, d in ICONS.items()}


def draw(name):
    file = OUT / f'{name}.webp'
    ART[name]().save(file, quality=90, method=4)
    return name


if __name__ == '__main__':
    with ThreadPoolExecutor(min(8, os.cpu_count() or 4)) as pool:
        for done in pool.map(draw, sys.argv[1:] or ART):
            print('drew', done)

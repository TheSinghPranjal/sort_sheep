#!/usr/bin/env python3
"""The bright, glossy art of the puzzle screen. Usage: python3 tool/art/game_art.py [name ...]

Shares its pieces with home_art.py. Sizes and frame order are what PenGeometry and SheepSprites expect.
"""
import colorsys
import math
import os
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

from home_art import GREENS, at, bloom, bush, head, leaf, linear, radial, ring, rock
from sheep_art import COLORS, H, POSES, W, clip
from sketch import cloud, ell, mix, new_rng, path, render

OUT = Path(__file__).resolve().parents[2] / 'assets/images'
INK = '#5A2413'
HEDGE_INK = '#0B4A10'
HEDGE = ['#0F7A14', '#1C8F18', '#2FA51C', '#49BC22', '#6BD02C']
TREE = ['#2E9A1B', '#45B41F', '#62C926', '#86DB33', '#A9EA48']
PETALS = ['#FF7FAE', '#FFFFFF', '#FFC928', '#C08BFF', '#FF9CC4']
FLOWERS = ['#FFC928', '#FF7FAE', '#B98AFF', '#FFFFFF']

# light, base, deep
WOOL = {
    'pink': ('#FFA3CF', '#FF5FA6', '#E53585'), 'yellow': ('#FFF07A', '#FFD21A', '#F5A300'),
    'blue': ('#7FA8FF', '#3D74F5', '#1C48CC'), 'purple': ('#BE8BFF', '#8F43F0', '#6420C6'),
    'orange': ('#FFB648', '#FF8F14', '#EA6500'), 'green': ('#B4F060', '#6CD026', '#3BA412'),
    'red': ('#FF7D72', '#F2353A', '#BE1428'), 'cyan': ('#8BE6FF', '#38BDF8', '#1290DE'),
    'white': ('#FFFFFF', '#FBF7F3', '#D9CEC8'), 'lavender': ('#F8DDFF', '#E4B4FF', '#C084EA'),
    'chocolate': ('#B8713F', '#8A4A22', '#5E2C10'), 'grey': ('#C9D1DC', '#97A2B2', '#6A7588'),
    'navy': ('#4A5AA8', '#26316F', '#131A47'), 'shy': ('#FFF4D8', '#EBD2A2', '#C79C60'),
}


# ---------------------------------------------------------------- sheep
def _bright(svg):
    """The pastel hair clips of sheep_art, with their colours turned up."""
    def up(m):
        h, l, s = colorsys.rgb_to_hls(*(int(m[0][i:i + 2], 16) / 255 for i in (1, 3, 5)))
        r, g, b = colorsys.hls_to_rgb(h, l, min(1, s * 1.9) if s > .2 else s)
        return f'#{round(r * 255):02X}{round(g * 255):02X}{round(b * 255):02X}'
    return re.sub('#[0-9A-F]{6}', up, svg)


def _wool(light, base, deep):
    return (f'<radialGradient id="wool" gradientUnits="userSpaceOnUse" cx="126" cy="92" r="130"><stop offset="0" stop-color="{light}"/>'
            f'<stop offset=".5" stop-color="{base}"/><stop offset="1" stop-color="{deep}"/></radialGradient>')


def _body(name):
    """A plump scalloped fleece, softly quilted."""
    light, _, deep = WOOL[name]
    puffs = ring(144, 134, 73, 57, 14, 22)
    s = ''.join(ell(x, y, r + 3.6, r + 3.6, INK) for x, y, r in puffs)
    s += ''.join(ell(x, y, r, r, 'url(#wool)') for x, y, r in puffs) + ell(144, 134, 80, 62, 'url(#wool)')
    for x, y, r in puffs + ring(144, 134, 56, 42, 9, 18):
        s += path(f'M{x - r * .7:.1f},{y + r * .45:.1f}A{r:.1f},{r:.1f} 0 0 0 {x + r * .7:.1f},{y + r * .45:.1f}', stroke=deep, sw=3, op=.45)
        s += ell(x - r * .25, y - r * .4, r * .36, r * .2, light, op=.8, rot=-24)
    return s


def _tuft(name):
    light, base, deep = WOOL[name]
    puffs = [(106, 98, 14), (182, 98, 14), (124, 101, 16), (164, 101, 16), (144, 103, 16), (124, 84, 18), (164, 84, 18), (144, 80, 19)]
    s = ''.join(ell(x, y, r + 2.6, r + 2.6, mix(deep, INK, .55)) for x, y, r in puffs)
    s += ''.join(ell(x, y, r, r, base) for x, y, r in puffs) + ell(144, 92, 36, 15, base)
    return s + ''.join(ell(x - 3, y - r * .4, r * .5, r * .3, light, op=.85, rot=-15) for x, y, r in puffs)


def _feet(kind):
    lean = {'fly': 14, 'crouch': 4}.get(kind, 0)
    s = ''
    for x, side in [(104, -1), (128, -.5), (160, .5), (184, 1)]:
        x += side * lean
        s += path(f'M{x - 10},218h20v24q0,4 -4,4h-12q-4,0 -4,-4Z', '#7A3B1E', INK, 3) + path(f'M{x - 5},238h7', stroke='#C07A4E', sw=2.6)
    return s


def _posed(name, front, legs='stand', sx=1.0, sy=1.0):
    """Big enough that stacked sheep touch, with just the hooves peeping out."""
    s = _feet(legs) + f'<g transform="translate(144 144) scale(1.1) translate(-144 -134)">{_body(name)}{front}</g>'
    return _wool(*WOOL[name]) + f'<g transform="translate(144 246) scale({sx} {sy}) translate(-144 -246)">{s}</g>'


def sheep(color, look=0, eyes='open', mouth='smile', legs='stand', ears=0, sx=1.0, sy=1.0, zzz=False, sparkle=False):
    defs, face = head(look, eyes, mouth, ears)
    s = defs + _posed(color, face + _tuft(color) + at(184, 88, 1.12, _bright(clip(COLORS[color][1], 0, 0))), legs, sx, sy)
    if zzz:
        d = 'M228,40h18l-18,20h18M254,12h14l-14,15h14'
        s += path(d, stroke='#FFFFFF', sw=10) + path(d, stroke='#1463F3', sw=5)
    if sparkle:
        s += ''.join(path(f'M{x},{y - 13}Q{x},{y} {x + 13},{y}Q{x},{y} {x},{y + 13}Q{x},{y} {x - 13},{y}Q{x},{y} {x},{y - 13}Z',
                          '#FFF04A', '#F79A00', 2) for x, y in [(30, 46), (256, 42), (268, 88)])
    return s


def sheet(color):
    img = Image.new('RGBA', (W * 4, H * 4))
    for i, pose in enumerate(POSES):
        img.paste(render(sheep(color, **pose), W, H), (W * (i % 4), H * (i // 4)))
    return img


def shy():
    """The mystery sheep: undyed wool, face behind a question mark."""
    s = ell(144, 146, 46, 46, '#FFFBEF', INK, 3.4)
    s += path('M127,134C126,112 164,110 163,133C162,148 145,147 145,160', stroke='#8A4A22', sw=11) + ell(145, 176, 6.5, 6.5, '#8A4A22')
    return render(_posed('shy', s + _tuft('shy')), W, H)


# ---------------------------------------------------------------- pens
PEN_W, PEN_H, SLOT = 440, 980, 190


def _ball(x, y, r, rng, pool=HEDGE, ink=HEDGE_INK, sw=3.5):
    """One clipped bush: a shaded ball with a few broad leaves catching the light."""
    s = ell(x, y, r + sw, r + sw, ink) + ell(x, y, r, r, 'url(#bush)')
    for i, a in enumerate((150, 30, 205, -25, -120, -60)):
        s += leaf(x + rng.uniform(-3, 3), y + r * .42, -90 + (a - 90) * .5 + rng.uniform(-10, 10), r * rng.uniform(.8, 1.15),
                  pool[min(4, 1 + i // 2 + rng.randrange(2))], pool[0], .42)
    return s


def _bush(pool=HEDGE):
    return radial('bush', pool[3], pool[2], pool[0], .42, .3)


def pen_back(capacity):
    rng, x = new_rng(2), SLOT * (capacity - 4)
    inner = f'M60,{900 + x}V176Q140,158 220,166Q300,158 380,176V{900 + x}Q220,{950 + x} 60,{900 + x}Z'
    s = '<radialGradient id="ground"><stop offset=".55" stop-color="#2E7A08" stop-opacity=".6"/><stop offset="1" stop-color="#2E7A08" stop-opacity="0"/></radialGradient>'
    s += '<linearGradient id="side"><stop offset="0" stop-color="#4F9C12" stop-opacity=".6"/><stop offset=".28" stop-color="#4F9C12" stop-opacity="0"/>' \
         '<stop offset=".72" stop-color="#4F9C12" stop-opacity="0"/><stop offset="1" stop-color="#4F9C12" stop-opacity=".6"/></linearGradient>'
    s += ell(220, 936 + x, 219, 43, 'url(#ground)') + path(inner, '#BDEB50') + f'<clipPath id="in"><path d="{inner}"/></clipPath><g clip-path="url(#in)">'
    for _ in range(150 * (730 + x) // 730):
        s += leaf(rng.uniform(60, 380), rng.uniform(170, 900 + x), rng.uniform(0, 360), rng.uniform(24, 40),
                  rng.choice(['#CBF567', '#B2E344', '#D6FA7C', '#A9DB3C']), '#A9DB3C', .4)
    s += path(inner, 'url(#side)') + '</g>'
    return render(s, PEN_W, PEN_H + x)


def pen_front(capacity):
    rng, x = new_rng(9), SLOT * (capacity - 4)
    n = 11 + round(x / 64)
    ys = [190 + (806 + x - 190) * i / (n - 1) for i in range(n)]
    balls = [(px, y, 43) for y in ys for px in (52, 388)]
    balls += [(side(px), py + x, r) for px, py, r in [(64, 858, 42), (102, 902, 41), (160, 924, 40)] for side in (lambda v: v, lambda v: 440 - v)]
    s = _bush() + ''.join(_ball(*b, rng) for b in balls + [(220, 931 + x, 40)])
    spots = [(40, 236), (402, 270), (60, 350), (386, 432), (38, 520), (404, 600), (58, 690), (388, 760)]
    spots += [((42, 400, 58, 386)[i % 4], 830 + i * 95) for i in range(x // 95)]
    spots += [(48, 846 + x), (108, 914 + x), (340, 908 + x)]
    return render(s + ''.join(bloom(bx, by, rng.uniform(18, 23), PETALS[i % 5], rng.uniform(0, 70)) for i, (bx, by) in enumerate(spots)), PEN_W, PEN_H + x)


def gate():
    """Low picket gate, hinged on its left edge."""
    rng = new_rng(6)
    s = linear('wood', '#FFD08A', '#F0A04E', '#CC7430')
    for y in (58, 108):
        s += path(f'M4,{y}H296V{y + 17}H4Z', '#D98A40', INK, 3.5)
    for i in range(7):
        x, top = 10 + i * 41, 34 - 14 * math.sin(math.pi * i / 6)
        s += path(f'M{x},{top + 12}L{x + 16},{top - 4}L{x + 32},{top + 12}V146H{x}Z', 'url(#wood)', INK, 3.5) + path(f'M{x + 8},{top + 18}V136', stroke='#FFE9BD', sw=4, op=.8)
    for x in range(8, 292, 13):
        y = 74 + 9 * math.sin(x / 24)
        s += leaf(x, y, rng.uniform(-80, 60), rng.uniform(20, 28), rng.choice(HEDGE[1:])) + leaf(x, y, rng.uniform(110, 250), rng.uniform(18, 25), rng.choice(HEDGE[1:]))
    return render(s + ''.join(bloom(x, 74 + 9 * math.sin(x / 24), 16, PETALS[i], i * 20) for i, x in enumerate((34, 106, 196, 266))), 300, 170)


def arch():
    rng = new_rng(12)
    spine = lambda t: (220 - 170 * math.cos(math.pi * t), 176 - 118 * math.sin(math.pi * t))
    s = _bush() + ''.join(_ball(*spine(i / 12), 32, rng, sw=3) for i in range(13))
    for i in range(9):
        x, y = spine(.05 + i * .1125)
        s += bloom(x, y + rng.uniform(-7, 7), rng.uniform(18, 24), PETALS[i % 5], i * 31)
    return render(s, 440, 220)


def badge():
    s = radial('b', '#FFFDF2', '#FFF3CF', '#FFE09A') + bloom(64, 64, 58, '#FFD02E', 9, 9)
    return render(s + ell(64, 64, 31, 31, 'url(#b)', '#B35A00', 4) + path('M48,65L60,78L82,50', stroke='#22A31A', sw=11), 128, 128)


# ---------------------------------------------------------------- scenery
def _tree(x, y, k, rng):
    t = path('M-16,4Q-7,-30 -13,-74H13Q7,-30 16,4Z', 'url(#bark)', '#6B3312', 3) + path('M-5,-8Q0,-34 -4,-66', stroke='#F0A868', sw=3, op=.7)
    crown = cloud(0, -120, 60, 60, 11)
    t += path(crown, 'url(#crown)', '#2C7A12', 4)
    t += bush(rng, (-56, -176, 56, -66), lambda a, b: (a / 52) ** 2 + ((b + 120) / 52) ** 2 < 1, 70, (17, 27), TREE)
    return at(x, y, k, t + ell(-18, -150, 26, 14, '#E6FF8A', op=.3, rot=-25))


def _cloud(x, y, k):
    puffs = [(-62, 4, 20), (-34, -10, 27), (2, -24, 35), (38, -8, 25), (64, 5, 18)]
    return at(x, y, k, '<rect x="-80" y="0" width="160" height="24" rx="12" fill="url(#cloud)"/>' + ''.join(ell(a, b, r, r, 'url(#cloud)') for a, b, r in puffs))


def garden(w, h, seed=3):
    """The same places as garden_art.garden, so the board sits in it as before."""
    rng = new_rng(seed)
    horizon = round(h * .30)
    s = (linear('sky', '#0580F5', '#068CFA', '#0A9DFD', '#4FD0FE', '#C4F8FF') + linear('lawn', '#D0F346', '#C8EE3D', '#BDE833', '#A6DB24', '#86C91A')
         + '<linearGradient id="cloud" gradientUnits="userSpaceOnUse" x1="0" y1="-56" x2="0" y2="26"><stop offset=".3" stop-color="#FFFFFF"/><stop offset="1" stop-color="#C4E6FF"/></linearGradient>'
         + linear('bark', '#B9682F', '#8F4A1E') + linear('far', '#8FD8A0', '#5DBB7C') + linear('near', '#C3EC5A', '#8FD440')
         + radial('crown', '#A9EA48', '#5CC425', '#2E9A1B', .4, .3) + _bush([HEDGE[1], *TREE[:4]]) + radial('sun', '#FFF58A', '#FFD91A', '#FFA800')
         + '<radialGradient id="glow"><stop offset=".3" stop-color="#FFF7A0" stop-opacity=".9"/><stop offset="1" stop-color="#FFF7A0" stop-opacity="0"/></radialGradient>'
         + '<radialGradient id="light"><stop offset="0" stop-color="#E4FF6B" stop-opacity=".5"/><stop offset="1" stop-color="#E4FF6B" stop-opacity="0"/></radialGradient>')
    s += f'<rect width="{w}" height="{horizon + 40}" fill="url(#sky)"/>'
    s += ell(w * .82, h * .09, 150, 150, 'url(#glow)') + ell(w * .82, h * .09, 58, 58, 'url(#sun)', '#FFB300', 3)
    for cx, cy, k in [(.2, .075, 1.1), (.55, .12, .8), (.04, .15, .8), (.33, .19, .78), (.62, .211, .7)]:
        s += _cloud(cx * w, cy * h, k)
    for base, amp, fill, ink, ph in [(-70, 46, 'far', '#6CC78A', .4), (-22, 34, 'near', '#9AD84A', 2.3)]:
        pts = ' '.join(f'L{x},{horizon + base - amp * math.sin(x / w * 5 + ph):.0f}' for x in range(0, w + 41, 40))
        s += path(f'M-20,{horizon + 60}L-20,{horizon + base}{pts}L{w + 60},{horizon + 60}Z', f'url(#{fill})', ink, 3)
    for start in range(0, w, 1080):
        for x, k in [(36, 1.03), (204, .77), (378, 1.1), (512, .82), (676, 1.0), (816, .94), (1022, 1.03)]:
            s += _tree(start + x, horizon + 6, k, rng)
    s += f'<rect y="{horizon + 20}" width="{w}" height="{h - horizon}" fill="url(#lawn)"/>'
    for _ in range(w * h // 130000):
        s += ell(rng.uniform(0, w), rng.uniform(horizon + 120, h), rng.uniform(140, 300), rng.uniform(30, 60), 'url(#light)')
    s += ell(w / 2, horizon + 52, w * .6, 12, '#3E9A10', op=.45)
    s += ''.join(_ball(x, horizon + 24 + rng.uniform(-4, 4), rng.uniform(28, 33), rng, [HEDGE[1], *TREE[:4]], '#1E6A12', 3) for x in range(-10, w + 40, 40))
    for i in range(w // 90):
        s += bloom(i * 90 + rng.uniform(10, 70), horizon + 28 + rng.uniform(-10, 12), rng.uniform(11, 17), FLOWERS[i % 4], rng.uniform(0, 70))
    tufts = ''
    for _ in range(w * h // 13000):
        x, y = rng.uniform(0, w), rng.uniform(horizon + 75, h)
        k = .7 + (y - horizon) / h
        tufts += f'M{x:.0f},{y:.0f}l{-7 * k:.1f},{-9 * k:.1f}M{x + 4:.0f},{y:.0f}l{1 * k:.1f},{-15 * k:.1f}M{x + 8:.0f},{y:.0f}l{8 * k:.1f},{-9 * k:.1f}'
    s += path(tufts, stroke='#74BE14', sw=3.2)
    for i in range(h // 34):  # flowers hug the edges, away from the board
        side = i % 2
        x = rng.uniform(0, w * .055) + side * w * .945
        s += bloom(x, horizon + 95 + i * 34 * (h - horizon - 95) / h + rng.uniform(-12, 12), rng.uniform(17, 26), rng.choice(PETALS), rng.uniform(0, 70))
    return render(s, w, h, 1).convert('RGB')


def corner():
    """Bottom-left planting; the right one is the same drawing flipped."""
    s = rock(100, 190, 1.0)
    for i, (x, a, n) in enumerate([(20, -84, 210), (70, -58, 220), (-10, -62, 200), (40, -36, 240), (110, -28, 200), (0, -20, 230), (60, -8, 220)]):
        s += leaf(x, 292, a, n, GREENS[1 + i % 3], '#0F6A18', .3)
    s += bloom(196, 84, 54, '#FFFFFF', 10, 8)
    return render(s, 340, 280)


def plaque():
    """Leaves that peep out behind one end of the level sign."""
    rng = new_rng(4)
    s = ''
    for x, y, a in [(30, 24, 200), (26, 40, 150), (34, 16, 250), (22, 84, 175), (24, 96, 130), (36, 104, 95), (20, 68, 215), (52, 108, 60), (52, 14, 290)]:
        s += leaf(x + 8, y, a + rng.uniform(-8, 8), 32, rng.choice(GREENS[1:4]), wide=.5)
    return render(s, 80, 128)


# ---------------------------------------------------------------- icons
def _line(d, sw=12):
    return path(d, stroke=INK, sw=sw)


def _shrub():
    body = path(cloud(54, 72, 40, 40, 9), 'url(#bush)', HEDGE_INK, 7)
    return _bush(TREE) + body + bush(new_rng(3), (18, 40, 90, 112), lambda x, y: math.hypot(x - 54, y - 74) < 34, 22, (18, 26), TREE)


HEART = 'M48,84C6,54 12,16 34,16C42,16 48,24 48,30C48,24 54,16 62,16C84,16 90,54 48,84Z'
EFFECTS = {
    'heart': lambda: radial('e', '#FF9DB8', '#FF3F72', '#E0124F') + path(HEART, 'url(#e)', '#8F0A2C', 4) + ell(32, 32, 8, 5, '#FFFFFF', op=.8, rot=-35),
    'leaf': lambda: leaf(8, 58, -20, 84, '#5CC425'),
    'petal': lambda: radial('e', '#FFE0EC', '#FF9CC4', '#FF6FA5') + path('M48,86C18,66 22,22 48,10C74,22 78,66 48,86Z', 'url(#e)', '#C93A78', 3.4),
    'flower': lambda: bloom(48, 48, 44, '#FFFFFF', 12),
}
ICONS = {
    'back': lambda: _line('M104,64H28M58,32L26,64L58,96', 13),
    'undo': lambda: _line('M30,46H78A29,29 0 0 1 78,104H44M52,20L26,46L52,72', 13),
    'restart': lambda: _line('M102,64A38,38 0 1 1 88,34M94,10V40H64', 12),
    'shuffle': lambda: _line('M12,38H30C60,38 66,92 96,92H112M12,92H30C44,92 52,80 58,70M72,56C78,46 86,38 96,38H112M98,20L116,38L98,56M98,74L116,92L98,110', 11),
    'hint': lambda: radial('i', '#FFFDE0', '#FFE94A', '#FFC400') + path('M46,86C44,72 26,64 26,44A38,36 0 0 1 102,44C102,64 84,72 82,86Z', 'url(#i)', INK, 7)
        + path('M47,88h34v14q-17,16 -34,0Z', '#E08A3C', INK, 6) + _line('M52,50l8,9l8,-9l8,9M60,60v22M70,60v22', 5),
    'add_hedge': lambda: _shrub() + ell(94, 34, 25, 25, '#FFFFFF', INK, 6) + path('M94,22v24M82,34h24', stroke='#22A31A', sw=8),
    'timer': lambda: path('M52,8h24v14H52Z', '#E08A3C', INK, 6) + ell(64, 70, 46, 46, '#FFFDF2', INK, 8) + path('M64,44V72L82,84', stroke='#E5262E', sw=9),
}

ART = {f'sheep/{c}': (lambda c=c: sheet(c)) for c in COLORS} | {'sheep/shy': shy} \
    | {f'hedges/pen_back_{n}': (lambda n=n: pen_back(n)) for n in (4, 5, 6, 8, 10)} \
    | {f'hedges/pen_front_{n}': (lambda n=n: pen_front(n)) for n in (4, 5, 6, 8, 10)} \
    | {'hedges/gate': gate, 'hedges/arch': arch, 'hedges/badge': badge,
       'game/garden_portrait': lambda: garden(1080, 2160), 'game/garden_landscape': lambda: garden(2160, 1200, 5),
       'game/corner': corner, 'game/plaque': plaque} \
    | {f'effects/{k}': (lambda d=d: render(d(), 96, 96)) for k, d in EFFECTS.items()} \
    | {f'game/icon_{k}': (lambda d=d: render(d(), 128, 128)) for k, d in ICONS.items()}


def draw(name):
    file = OUT / f'{name}.webp'
    file.parent.mkdir(parents=True, exist_ok=True)
    ART[name]().save(file, quality=90, method=4)
    return name


if __name__ == '__main__':
    with ThreadPoolExecutor(min(8, os.cpu_count() or 4)) as pool:
        for done in pool.map(draw, sys.argv[1:] or ART):
            print('drew', done)

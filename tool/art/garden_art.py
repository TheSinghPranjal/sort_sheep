"""Hedges, scenery and unlockable decorations."""
import math

from sketch import (INK, LEAVES, add_paper, bumpy, cloud, ell, flower, foliage, g, hatch, leaf, mix, new_rng,
                    outline, path, render, shape)

PEN_W, PEN_H = 440, 980
PETALS = ['#F7C3CE', '#FFF6E6', '#F5D77A', '#CDBBE8', '#F4B07C']
WOOD, WOOD_DARK = '#D2AC7F', '#B08A60'


# ---------------------------------------------------------------- hedge pen
# A pen for four sheep is PEN_H tall. Taller ones are stretched in the middle by
# one slot per extra sheep, so tops, floors and leaves keep their size.
SLOT = 190


def pen_height(capacity):
    return PEN_H + SLOT * (capacity - 4)


def pen_back(capacity=4):
    rng, x = new_rng(2), SLOT * (capacity - 4)
    floor = 890 + x
    inner = f'M70,{floor}L70,190Q112,150 220,168Q328,150 370,190L370,{floor}Q220,{floor + 50} 70,{floor}Z'
    s = g(ell(220, 936 + x, 200, 22, '#4F6B40', op=.35), 'blur')
    s += g(path(inner, '#DCE8C2'), 'wash')
    s += f'<clipPath id="in"><path d="{inner}"/></clipPath><g clip-path="url(#in)">'
    s += g(''.join(leaf(rng.uniform(50, 380), rng.uniform(150, 880 + x), rng.uniform(0, 360), rng.uniform(18, 30),
                        rng.choice(['#CFDFB0', '#C6D9A6', '#E4EED0']), '#A9C088', .5)
                   for _ in range(170 * (730 + x) // 730)))
    s += g(path(f'M62,180h46v{740 + x}h-46ZM332,180h46v{740 + x}h-46Z', '#7F9F68', op=.4), 'blur')
    s += '</g>' + g(path('M70,186Q112,152 220,168Q328,152 370,186', stroke='#8FA873', sw=3), 'pencil')
    s += f'<g transform="translate(0 {x})">'  # plank floor
    s += shape('M70,872Q220,852 370,872L378,914Q220,946 62,914Z', WOOD, 3)
    s += g(path('M120,866l-8,60M172,861l-4,72M222,860v74M272,861l4,72M322,866l8,60', stroke=WOOD_DARK, sw=2.4), 'pencil')
    return add_paper(render(s + '</g>', PEN_W, pen_height(capacity)), .06, 2)


def _walls(x):
    """Trimmed-bush outline: two leafy sides that join in a rounded base."""
    n = 10 + round(x / 72)
    ys = [128 + (738 + x - 128) * i / (n - 1) for i in range(n)]
    inner = [(60 if i == 0 else 84 if i % 2 else 75, y) for i, y in enumerate(ys)]
    outer = [(22 if i == 0 else 10 if i % 2 else 16, y) for i, y in enumerate(ys)]
    base = [(76, 806), (90, 872), (150, 900), (220, 908), (290, 900), (350, 872), (364, 806)]
    under = [(430, 790), (420, 862), (384, 926), (312, 956), (220, 966), (128, 956), (56, 926), (20, 862), (10, 790)]
    down = lambda pts: [(px, py + x) for px, py in pts]
    flip = lambda pts: [(440 - px, py) for px, py in pts]
    return inner + down(base) + flip(inner[::-1]) + flip(outer) + down(under) + outer[:0:-1] + [outer[0]]


def pen_front(capacity=4):
    rng, x = new_rng(9), SLOT * (capacity - 4)
    h = pen_height(capacity)

    def inside(px, py):
        side = 12 < px < 74 or 366 < px < 428
        if py < 872 + x:
            return side and py > 140
        d = ((px - 220) / 208) ** 2
        return py - x < 958 - 74 * d * d and (py - x > 912 - 34 * d or side)
    d = bumpy(_walls(x))
    s = g(path(d, '#6E9860'), 'wash')
    s += f'<clipPath id="w"><path d="{d}"/></clipPath><g clip-path="url(#w)">'
    s += g(foliage(rng, inside, (10, 136, 430, 962 + x), 620 * h // PEN_H, (17, 28)))
    s += hatch(6, 150, 40, 940 + x, 13, '#3F6240', op=.35) + hatch(398, 150, 436, 940 + x, 13, '#3F6240', op=.5) + '</g>'
    s += outline(d, 4, '#4E6A45')
    blooms = [(34, 196), (404, 262), (54, 372), (388, 448), (24, 560), (414, 640), (50, 742), (392, 806)]
    blooms += [((30, 406, 52, 390)[i % 4], 872 + i * 95) for i in range(x // 95)]
    blooms += [(110, 932 + x), (332, 930 + x), (40, 872 + x)]
    for i, (bx, by) in enumerate(blooms):
        s += flower(bx, by, rng.uniform(12, 17), PETALS[i % 5], rot=rng.uniform(0, 70))
    # Inset, so bulging leaves stay on the canvas.
    s = f'<g transform="translate(220 {h - 55}) scale(.91 .95) translate(-220 {35 - h})">{s}</g>'
    return add_paper(render(s, PEN_W, h), .06, 3)


def gate():
    """Low picket gate, hinged on its left edge."""
    rng = new_rng(6)
    s = ''
    for y in (58, 108):
        s += shape(f'M4,{y}L296,{y - 3}L296,{y + 15}L4,{y + 18}Z', mix(WOOD, '#8A6A45', .15), 3)
    for i in range(7):
        x = 10 + i * 41
        top = 34 - 14 * math.sin(math.pi * i / 6)
        s += shape(f'M{x},{top + 12}L{x + 16},{top - 4}L{x + 32},{top + 12}L{x + 31},146L{x + 1},146Z', mix(WOOD, '#FFF1D6', .25), 3)
        s += g(path(f'M{x + 10},{top + 26}v60M{x + 21},{top + 40}v74', stroke=WOOD_DARK, sw=1.8, op=.7), 'pencil')
    for x in range(0, 300, 11):
        y = 70 + 10 * math.sin(x / 24)
        s += leaf(x, y, rng.uniform(-70, 70), rng.uniform(17, 25), rng.choice(LEAVES[:5]))
        s += leaf(x, y, rng.uniform(110, 250), rng.uniform(15, 22), rng.choice(LEAVES[:5]))
    for i, x in enumerate((34, 106, 196, 266)):
        s += flower(x, 70 + 10 * math.sin(x / 24), 13, PETALS[i % 3], rot=i * 20)
    return add_paper(render(s, 300, 170), .06, 4)


def arch():
    rng = new_rng(12)

    def spine(t):
        a = math.pi * (1 - t)
        return 220 + 178 * math.cos(a), 168 - 106 * math.sin(a)
    s = g(path('M42,170C60,30 380,30 398,170', stroke='#7A5C42', sw=9), 'pencil')
    for i in range(230):
        x, y = spine(rng.random())
        s += leaf(x + rng.uniform(-16, 16), y + rng.uniform(-15, 15), rng.uniform(0, 360), rng.uniform(18, 29),
                  rng.choice(LEAVES if i < 90 else LEAVES[1:5]))
    for i in range(9):
        x, y = spine(.04 + i * .115)
        s += flower(x, y + rng.uniform(-7, 7), rng.uniform(15, 21), PETALS[i % 5], rot=i * 31)
    return add_paper(render(s, 440, 220), .06, 5)


def badge():
    s = flower(64, 64, 56, '#FFE9A8', '#FFFDF4', 9, sw=3)
    s += ell(64, 64, 29, 29, '#FFFDF4', INK, 3)
    s += path('M49,65L60,77L81,51', stroke='#5F8955', sw=9)
    return render(g(s, 'washS'), 128, 128)


# ---------------------------------------------------------------- scenery
def _tree(x, y, s, rng, tone=0.0):
    c = lambda h: mix(h, '#DBEEF6', tone)
    body = cloud(0, -120, 62, 66, 10, rng, .12)
    t = shape('M-11,0Q-5,-40 -9,-74L9,-74Q5,-40 12,0Z', c('#A88564'), 3) + shape(body, c('#93B57C'), 3.4, c('#55704A'))
    t += foliage(rng, lambda px, py: (px / 54) ** 2 + ((py + 120) / 58) ** 2 < 1, (-56, -180, 56, -60), 70, (13, 20),
                 [c(h) for h in LEAVES])
    return f'<g transform="translate({x},{y}) scale({s})">{t}</g>'


def garden(w, h, seed=3):
    rng = new_rng(seed)
    horizon = h * .30
    s = '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#B8D6E6"/>' \
        '<stop offset=".6" stop-color="#DBEEF6"/><stop offset="1" stop-color="#FFF4DF"/></linearGradient>' \
        '<linearGradient id="lawn" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#CFE0AB"/>' \
        '<stop offset="1" stop-color="#B3CC90"/></linearGradient>'
    s += g(f'<rect x="-40" y="-40" width="{w + 80}" height="{horizon + 160}" fill="url(#sky)"/>', 'washL')
    s += g(ell(w * .82, h * .09, 120, 120, '#FFEFB8', op=.9), 'blur') + shape(cloud(w * .82, h * .09, 56, 56, 16), '#FBDD8A', 3, '#C9A255')
    for cx, cy, k in [(w * .2, h * .075, 1.1), (w * .55, h * .13, .75), (w * .04, h * .17, .8)]:
        s += shape(cloud(cx, cy, 105 * k, 32 * k, 9, rng, .2), '#FFFDF6', 2.6, '#A9BECA', 'washS')
        s += g(hatch(cx - 80 * k, cy + 8 * k, cx + 70 * k, cy + 34 * k, 11, '#B9CCD6', op=.6))
    for base, amp, col, ph in [(-70, 46, '#C5DBC4', .4), (-22, 34, '#BFD6A8', 2.3)]:
        pts = ' '.join(f'L{x},{horizon + base - amp * math.sin(x / w * 5 + ph):.0f}' for x in range(0, w + 41, 40))
        d = f'M-20,{horizon + 130}L-20,{horizon + base}{pts}L{w + 60},{horizon + 130}Z'
        s += shape(d, col, 3, '#8CA67E')
    for i in range(int(w / 150)):
        s += _tree(40 + i * 160 + rng.uniform(-30, 30), horizon + rng.uniform(-6, 16), rng.uniform(.75, 1.15), rng, .22)
    s += g(f'<rect x="-40" y="{horizon}" width="{w + 80}" height="{h - horizon + 60}" fill="url(#lawn)"/>', 'washL')
    edge = [(x, horizon + 14 + 7 * math.sin(x)) for x in range(-30, w + 60, 46)]
    top = bumpy(edge).rsplit('A', 1)[0]
    s += shape(f'{top}V{horizon + 52}H-30Z', '#8FB277', 3, '#5F7F52')
    tufts = ''
    for _ in range(int(w * h / 9000)):
        x, y = rng.uniform(0, w), rng.uniform(horizon + 60, h)
        k = .7 + (y - horizon) / h
        tufts += f'M{x:.0f},{y:.0f}l{-5 * k:.1f},{-14 * k:.1f}M{x + 5:.0f},{y:.0f}l{1 * k:.1f},{-18 * k:.1f}M{x + 10:.0f},{y:.0f}l{6 * k:.1f},{-13 * k:.1f}'
    s += g(path(tufts, stroke='#86A568', sw=2.2, op=.6), 'pencil')
    for _ in range(int(h / 22)):  # flowers hug the edges, away from the board
        side = rng.choice((0, 1))
        x = rng.uniform(0, w * .07) + side * w * .93
        s += flower(x, rng.uniform(horizon + 90, h), rng.uniform(10, 17), rng.choice(PETALS), rot=rng.uniform(0, 70))
    for x in range(-10, w + 40, 24):
        s += leaf(x, h + 6, rng.uniform(-125, -55), rng.uniform(46, 90), rng.choice(LEAVES))
    # Overscan, so wobbling edges never show a gap at the border.
    s = f'<g transform="translate({w / 2} {h / 2}) scale(1.02) translate({-w / 2} {-h / 2})">{s}</g>'
    return add_paper(render(s, w, h, 1), .08, 6).convert('RGB')


def paper():
    from PIL import Image
    return add_paper(Image.new('RGB', (512, 512), '#FFF6E4'), .08, 8)


# ---------------------------------------------------------------- decorations
def flower_bed():
    rng = new_rng(4)
    s = shape('M30,230Q210,180 390,230Q400,290 210,296Q20,290 30,230Z', '#A37B58')
    for i in range(15):
        x, y = 52 + i * 22.5, 226 + 14 * math.sin(i * 2)
        s += g(path(f'M{x},{y}q4,-40 0,-{70 + i % 4 * 14}', stroke='#5F8955', sw=5), 'pencil')
        s += leaf(x, y - 22, -30, 30, LEAVES[i % 5]) + leaf(x, y - 34, 210, 28, LEAVES[(i + 2) % 5])
        s += flower(x, y - 72 - i % 4 * 14, rng.uniform(19, 26), PETALS[i % 5], rot=i * 17, sw=2.2)
    return render(s, 420, 310)


def tree():
    return render(_tree(160, 385, 1.95, new_rng(8)), 320, 400)


def fence():
    s = ''
    for y in (70, 130):
        s += shape(f'M6,{y}L414,{y - 5}L414,{y + 15}L6,{y + 20}Z', mix(WOOD, '#8A6A45', .12))
    for i in range(6):
        x = 14 + i * 70
        s += shape(f'M{x},48L{x + 21},22L{x + 42},48L{x + 41},200L{x + 1},200Z', mix(WOOD, '#FFF1D6', .35))
        s += g(path(f'M{x + 13},66v90M{x + 28},90v80', stroke=WOOD_DARK, sw=2), 'pencil')
    return render(s, 420, 210)


def garden_path():
    s = ''
    for i, (x, y) in enumerate([(210, 24), (160, 62), (228, 92), (164, 140), (250, 172), (170, 226), (276, 254), (176, 322), (300, 350)]):
        k = .45 + i * .085
        s += shape(cloud(x, y, 62 * k, 30 * k, 8, new_rng(i), .2), ['#E5D6BC', '#D9C6A8', '#EBDFCA'][i % 3])
        s += hatch(x - 30 * k, y + 2, x + 40 * k, y + 20 * k, 8, '#A88F70', op=.4)
    return render(s, 420, 400)


def pond():
    s = shape('M30,140C30,60 130,40 210,44C310,40 392,70 392,140C392,214 300,236 206,234C110,236 30,212 30,140Z', '#9DCBE0')
    s += g(path('M100,110q30,-14 60,0M220,150q36,-14 70,0M130,180q24,-10 48,0', stroke='#F4FBFF', sw=5), 'pencil')
    for i in range(17):
        a = i / 17 * 2 * math.pi
        s += shape(cloud(211 + 180 * math.cos(a), 140 + 94 * math.sin(a), 24, 17, 6, new_rng(i), .2), ['#D8CDBB', '#C5B8A3', '#E6DDCE'][i % 3])
    s += shape('M240,120a34,18 0 1 1 -10,-12l12,8Z', '#86AD6C') + flower(262, 106, 18, '#F7C3CE', sw=2.4)
    return render(s, 420, 270)


def bird_house():
    s = shape('M92,170L108,170L110,395L90,395Z', WOOD_DARK)
    s += shape('M44,90L156,90L150,186L50,186Z', '#F0C9A2') + shape('M100,14L184,96L166,106L100,44L34,106L16,96Z', '#D98B84')
    s += ell(100, 124, 20, 20, '#6B5344') + shape('M94,158h12v20h-12Z', WOOD)
    s += shape('M100,130q-14,-16 4,-22q18,0 16,18l10,2l-10,6q-8,8 -20,-4Z', '#8ABDE6') + ell(109, 115, 2.6, 2.6, '#3E2E25')
    s += flower(60, 176, 14, '#F7C3CE', sw=2.2) + flower(144, 176, 14, '#F5D77A', '#D98B84', sw=2.2)
    return render(s, 200, 400)


def bench():
    s = ''
    for x in (44, 336):
        s += shape(f'M{x},40h22v210h-22Z', WOOD_DARK)
    for y in (48, 82):
        s += shape(f'M20,{y}L384,{y - 3}L384,{y + 21}L20,{y + 24}Z', WOOD)
    s += shape('M8,142L394,138L402,172L2,176Z', mix(WOOD, '#FFF1D6', .3))
    s += shape('M52,178h20v76h-20ZM330,178h20v76h-20Z', WOOD_DARK)
    s += g(path('M40,158h130M210,156h150M60,62h110M220,96h120', stroke=WOOD_DARK, sw=2.2), 'pencil')
    return render(s, 406, 260)


def butterfly(color='#F4B07C', size=96):
    d1 = 'M48,50C30,14 4,14 8,38C10,54 30,58 48,52C28,58 18,74 30,82C40,88 48,68 48,54Z'
    d2 = 'M48,50C66,14 92,14 88,38C86,54 66,58 48,52C68,58 78,74 66,82C56,88 48,68 48,54Z'
    s = shape(d1, color, 3) + shape(d2, color, 3) + ell(26, 36, 7, 6, '#FFF4DF', op=.8) + ell(70, 36, 7, 6, '#FFF4DF', op=.8)
    s += ell(48, 52, 4, 17, INK) + path('M48,36q-4,-14 -12,-16M48,36q4,-14 12,-16', stroke=INK, sw=2.4)
    k = size / 96
    return f'<g transform="scale({k})">{s}</g>'


def butterflies():
    s = f'<g transform="translate(20,90) rotate(-14)">{butterfly("#F3A7B8", 120)}</g>'
    s += f'<g transform="translate(150,10) rotate(16)">{butterfly("#F5D77A", 96)}</g>'
    s += f'<g transform="translate(190,140) rotate(8)">{butterfly("#B9A1D9", 84)}</g>'
    return render(s, 300, 250)


DECORATIONS = dict(flower_bed=flower_bed, tree=tree, fence=fence, path=garden_path, pond=pond, bird_house=bird_house,
                   butterflies=butterflies, bench=bench)


def effects():
    heart = 'M48,84C6,54 12,16 34,16C42,16 48,24 48,30C48,24 54,16 62,16C84,16 90,54 48,84Z'
    return {
        'heart': shape(heart, '#F08A9E', 4), 'leaf': leaf(8, 58, -20, 84, '#8BAF73', op=.9),
        'petal': shape('M48,86C18,66 22,22 48,10C74,22 78,66 48,86Z', '#F7C3CE', 3.4),
        'butterfly': butterfly('#F4B07C'), 'butterfly_blue': butterfly('#96C6E7'),
        'flower': flower(48, 48, 42, '#FFF6E6', rot=12, sw=3),
    }

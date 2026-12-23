"""Pencil-and-watercolour garden scenery."""
import math

from sketch import (INK, LEAVES, add_paper, bumpy, cloud, ell, flower, foliage, g, hatch, leaf, mix, new_rng,
                    path, render, shape)

PETALS = ['#F7C3CE', '#FFF6E6', '#F5D77A', '#CDBBE8', '#F4B07C']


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


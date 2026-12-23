"""Shared pencil-and-watercolour toolkit: SVG snippets in, textured images out."""
import io
import math
import random
import subprocess

import numpy as np
from PIL import Image

INK = '#6B5344'
LEAVES = ['#5F8955', '#739B62', '#8BAF73', '#A8BF8B', '#B5CF91', '#466B44']

FILTERS = '''
<filter id="pencil" x="-10%" y="-10%" width="120%" height="120%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="7" result="n"/>
  <feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G" result="d"/>
  <feTurbulence type="fractalNoise" baseFrequency="0.7" numOctaves="2" seed="3"/>
  <feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  2.2 0 0 0 -0.15" result="g"/>
  <feComposite in="d" in2="g" operator="in" result="grain"/>
  <feComponentTransfer in="d" result="soft"><feFuncA type="linear" slope="0.6"/></feComponentTransfer>
  <feMerge><feMergeNode in="soft"/><feMergeNode in="grain"/></feMerge>
</filter>
<filter id="wash" x="-10%" y="-10%" width="120%" height="120%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="7" result="n"/>
  <feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G" result="d"/>
  <feTurbulence type="fractalNoise" baseFrequency="0.022" numOctaves="4" seed="11"/>
  <feColorMatrix values="1.5 0 0 0 0.1  1.5 0 0 0 0.1  1.5 0 0 0 0.1  0 0 0 0 1" result="b"/>
  <feComposite in="d" in2="b" operator="arithmetic" k1="0.34" k2="0.68" k3="0" k4="0"/>
</filter>
<filter id="pencil2" x="-10%" y="-10%" width="120%" height="120%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="0.022" numOctaves="3" seed="23" result="n"/>
  <feDisplacementMap in="SourceGraphic" in2="n" scale="13" xChannelSelector="G" yChannelSelector="R" result="d"/>
  <feTurbulence type="fractalNoise" baseFrequency="0.6" numOctaves="2" seed="5"/>
  <feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  3.4 0 0 0 -0.9" result="g"/>
  <feComposite in="d" in2="g" operator="in"/>
</filter>
<filter id="washS" x="-10%" y="-10%" width="120%" height="120%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="7" result="n"/>
  <feDisplacementMap in="SourceGraphic" in2="n" scale="5" xChannelSelector="R" yChannelSelector="G"/>
</filter>
<filter id="washL" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB">
  <feTurbulence type="fractalNoise" baseFrequency="0.0045 0.007" numOctaves="3" seed="11"/>
  <feColorMatrix values="1.6 0 0 0 0  1.6 0 0 0 0  1.6 0 0 0 0  0 0 0 0 1" result="b"/>
  <feComposite in="SourceGraphic" in2="b" operator="arithmetic" k1="0.17" k2="0.87" k3="0" k4="0"/>
</filter>
<filter id="blur"><feGaussianBlur stdDeviation="6"/></filter>
<filter id="blurS"><feGaussianBlur stdDeviation="2.5"/></filter>
'''


def render(body, w, h, scale=2):
    """Rasterises at `scale`x and downsamples, for soft clean edges."""
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w * scale}" height="{h * scale}" '
           f'viewBox="0 0 {w} {h}"><defs>{FILTERS}</defs>{body}</svg>')
    png = subprocess.run(['rsvg-convert', '--unlimited'], input=svg.encode(),
                         capture_output=True, check=True).stdout
    img = Image.open(io.BytesIO(png)).convert('RGBA')
    return img.resize((w, h), Image.LANCZOS) if scale != 1 else img


def add_paper(img, strength=0.06, seed=1):
    """Multiplies paper grain into the colour channels and leaves alpha alone."""
    rng = np.random.default_rng(seed)
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    fine = rng.random((h, w))
    coarse = np.asarray(Image.fromarray((rng.random((h // 3 + 1, w // 3 + 1)) * 255)
                        .astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255
    a[..., :3] *= (1 - strength * (0.5 * fine + 0.5 * coarse))[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), img.mode)


def mix(a, b, t):
    pa, pb = ([int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in (a, b))
    return '#' + ''.join(f'{round(x + (y - x) * t):02X}' for x, y in zip(pa, pb))


def g(content, flt=None, tf=None, op=None):
    attrs = (f' filter="url(#{flt})"' if flt else '') + (f' transform="{tf}"' if tf else '') \
        + (f' opacity="{op}"' if op is not None else '')
    return f'<g{attrs}>{content}</g>'


def path(d, fill='none', stroke=None, sw=3.0, op=1.0):
    s = f' stroke="{stroke}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"' if stroke else ''
    return f'<path d="{d}" fill="{fill}"{s} opacity="{op}"/>'


def ell(x, y, rx, ry, fill='none', stroke=None, sw=3.0, op=1.0, rot=0):
    s = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ''
    return (f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}"{s} opacity="{op}" '
            f'transform="rotate({rot} {x:.1f} {y:.1f})"/>')


def shape(d, fill, sw=3.0, ink=INK, wash='wash'):
    """Watercolour fill plus an outline drawn twice, the way a pencil goes over a line again."""
    return g(path(d, fill), wash) + outline(d, sw, ink)


def outline(d, sw=3.0, ink=INK):
    return g(path(d, stroke=ink, sw=sw * .78), 'pencil') + g(path(d, stroke=ink, sw=sw * .55), 'pencil2', op=.8)


def hatch(x0, y0, x1, y1, step, ink, slant=.7, sw=1.7, op=.4, rng=None):
    """Loose diagonal shading strokes filling a box."""
    rng = rng or random.Random(5)
    d, x, n = '', x0 - (y1 - y0) * slant, y1 - y0
    while x < x1:
        a, b = rng.uniform(0, .18), rng.uniform(.82, 1)
        d += f'M{x + n * slant * (1 - a) + rng.uniform(-1, 1):.1f},{y0 + n * a:.1f}L{x + n * slant * (1 - b):.1f},{y0 + n * b:.1f}'
        x += step * rng.uniform(.75, 1.25)
    return g(path(d, stroke=ink, sw=sw, op=op), 'pencil')


def bumpy(points, bulge=1.0):
    """A closed cloud outline through `points`, each step bulging outwards."""
    d = f'M{points[0][0]:.1f},{points[0][1]:.1f}'
    for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
        r = math.hypot(x1 - x0, y1 - y0) / 2 * 1.12 / bulge
        d += f'A{r:.1f},{r:.1f} 0 0 1 {x1:.1f},{y1:.1f}'
    return d + 'Z'


def cloud(cx, cy, rx, ry, n, rng=None, jitter=0.0, phase=0.0):
    pts = []
    for i in range(n):
        a = phase + 2 * math.pi * (i + (rng.uniform(-jitter, jitter) if rng else 0)) / n
        pts.append((cx + rx * math.cos(a), cy + ry * math.sin(a)))
    return bumpy(pts)


def leaf(x, y, ang, s, fill, ink='#466B44', op=0.55):
    d = f'M0,0Q{s * .45:.1f},{-s * .42:.1f} {s:.1f},0Q{s * .45:.1f},{s * .42:.1f} 0,0Z'
    return (f'<g transform="translate({x:.1f},{y:.1f}) rotate({ang:.0f})"><path d="{d}" fill="{fill}"/>'
            f'<path d="{d}M0,0L{s * .75:.1f},0" fill="none" stroke="{ink}" stroke-width="1.2" opacity="{op}"/></g>')


def flower(x, y, r, petal, centre='#F5D77A', n=5, rot=0, sw=1.6):
    s = ''
    for i in range(n):
        a = math.radians(rot) + 2 * math.pi * i / n
        s += ell(x + r * .62 * math.cos(a), y + r * .62 * math.sin(a), r * .5, r * .42, petal, INK, sw, 1,
                 round(math.degrees(a)))
    return s + ell(x, y, r * .34, r * .34, centre, INK, sw)


def foliage(rng, inside, box, count, size=(16, 26), colors=LEAVES):
    """Scatters leaves where `inside(x, y)` holds; later leaves are lighter, like light falling on a bush."""
    x0, y0, x1, y1 = box
    out = []
    tries = 0
    while len(out) < count and tries < count * 40:
        tries += 1
        x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
        if not inside(x, y):
            continue
        t = len(out) / count
        pool = colors[5:] + colors[:2] if t < .3 else colors[:3] if t < .7 else colors[2:5]
        out.append(leaf(x, y, rng.uniform(0, 360), rng.uniform(*size), rng.choice(pool)))
    return ''.join(out)


def new_rng(seed):
    return random.Random(seed)

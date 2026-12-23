"""The one master sheep. Colours and poses are parameters, never redrawn."""
import math

from PIL import Image

from sketch import INK, add_paper, cloud, ell, flower, g, hatch, mix, outline, path, render, shape

W, H = 288, 256
# wool, hair clip
COLORS = {
    'pink': ('#F3A7B8', 'heart'), 'yellow': ('#F5D77A', 'star'), 'blue': ('#8ABDE6', 'bow'),
    'purple': ('#A488D2', 'moon'), 'orange': ('#F2A163', 'sun'), 'green': ('#9CC58A', 'leaf'),
    'red': ('#D8756F', 'berry'), 'cyan': ('#7FD0CC', 'drop'), 'white': ('#FCF8EE', 'daisy'),
    'lavender': ('#E2C8EE', 'gem'), 'chocolate': ('#9C7458', 'button'), 'grey': ('#A3A8AE', 'clover'),
    'navy': ('#5A6FA8', 'snow'),
}
POSES = [
    dict(), dict(eyes='blink'), dict(look=-1), dict(look=1), dict(eyes='happy', mouth='open'),
    dict(eyes='wide', mouth='o', ears=-18), dict(eyes='open', mouth='open', ears=-12, legs='dangle'),
    dict(sy=.92, sx=1.05, legs='crouch', ears=10), dict(eyes='open', mouth='open', ears=-30, legs='fly', sy=1.03, sx=.98),
    dict(eyes='blink', sy=.90, sx=1.07, legs='crouch', ears=16), dict(eyes='happy', sy=1.03, sx=.98, ears=-10),
    dict(eyes='sleep', mouth='sleep', ears=12, zzz=True),
    dict(eyes='happy', mouth='open', ears=-26, legs='fly', sparkle=True),
]
FACE, EAR = '#FBE6D0', '#F2B9A8'


def clip(kind, x, y):
    s = {
        'heart': lambda: path(f'M{x},{y + 13}C{x - 24},{y - 4} {x - 11},{y - 20} {x},{y - 7}C{x + 11},{y - 20} {x + 24},{y - 4} {x},{y + 13}Z', '#D95F7E', INK, 2.4),
        'star': lambda: path('M' + 'L'.join(f'{x + (15 if i % 2 == 0 else 7) * math.sin(i * .6283):.1f},{y - (15 if i % 2 == 0 else 7) * math.cos(i * .6283):.1f}' for i in range(10)) + 'Z', '#E8963A', INK, 2.4),
        'bow': lambda: path(f'M{x},{y}L{x - 19},{y - 11}Q{x - 23},{y} {x - 19},{y + 11}ZM{x},{y}L{x + 19},{y - 11}Q{x + 23},{y} {x + 19},{y + 11}Z', '#4C7FB8', INK, 2.4) + ell(x, y, 5, 6, '#7FB0DE', INK, 2),
        'moon': lambda: path(f'M{x + 5},{y - 15}A15,15 0 1 0 {x + 13},{y + 8}A13,13 0 0 1 {x + 5},{y - 15}Z', '#F7E29A', INK, 2.4),
        'sun': lambda: ''.join(path(f'M{x},{y}m0,-11l0,-7', stroke='#C9622B', sw=4).replace('<path', f'<path transform="rotate({a} {x} {y})"') for a in range(0, 360, 45)) + ell(x, y, 10, 10, '#FFE08A', INK, 2.2),
        'leaf': lambda: path(f'M{x - 17},{y + 11}Q{x - 15},{y - 15} {x + 17},{y - 13}Q{x + 13},{y + 15} {x - 17},{y + 11}ZM{x - 17},{y + 11}L{x + 7},{y - 5}', '#4F8A4A', INK, 2.4),
        'berry': lambda: ell(x - 9, y + 5, 8.5, 8.5, '#A8323C', INK, 2.2) + ell(x + 9, y + 5, 8.5, 8.5, '#A8323C', INK, 2.2) + path(f'M{x - 9},{y - 3}Q{x - 2},{y - 14} {x + 3},{y - 15}Q{x + 8},{y - 9} {x + 9},{y - 3}', stroke='#4F7A45', sw=3),
        'drop': lambda: path(f'M{x},{y - 17}C{x + 8},{y - 5} {x + 13},{y} {x + 12},{y + 6}A12,11 0 0 1 {x - 12},{y + 6}C{x - 13},{y} {x - 8},{y - 5} {x},{y - 17}Z', '#2F8C94', INK, 2.4) + ell(x - 4, y + 5, 2.5, 4, '#D6F3F1'),
        'daisy': lambda: flower(x, y, 17, '#FFD3DC', '#F0B93C', 6, 10, 1.8),
        'gem': lambda: path(f'M{x - 10},{y - 10}L{x + 10},{y - 10}L{x + 17},{y - 1}L{x},{y + 15}L{x - 17},{y - 1}ZM{x - 17},{y - 1}L{x + 17},{y - 1}', '#B04FA8', INK, 2.4),
        'button': lambda: ell(x, y, 15, 15, '#F7D36B', INK, 2.4) + ''.join(ell(x + a, y + b, 2.4, 2.4, INK) for a in (-5, 5) for b in (-5, 5)),
        'clover': lambda: path(f'M{x},{y + 4}Q{x + 2},{y + 14} {x + 8},{y + 18}', stroke='#4F7A45', sw=4) + ''.join(ell(x + a, y + b, 8.5, 8.5, '#6DA85C', INK, 2.2) for a, b in ((-8, 1), (8, 1), (0, -10))),
        'snow': lambda: ell(x, y, 18, 18, '#EAF4FB', INK, 2.2) + path(''.join(f'M{x - 12 * math.cos(a):.1f},{y - 12 * math.sin(a):.1f}L{x + 12 * math.cos(a):.1f},{y + 12 * math.sin(a):.1f}' for a in (0, 1.047, 2.094)), stroke='#5A8FC0', sw=3.4),
    }[kind]()
    return g(s)


def legs(kind, wool):
    out = ''
    spots = {  # x, top y, length, lean
        'stand': [(98, 204, 38, 0), (124, 210, 36, 0), (164, 210, 36, 0), (190, 204, 38, 0)],
        'crouch': [(92, 196, 46, -5), (122, 200, 46, -2), (166, 200, 46, 2), (196, 196, 46, 5)],
        'dangle': [(102, 204, 42, 3), (126, 208, 42, 2), (162, 208, 42, -2), (186, 204, 42, -3)],
        'fly': [(84, 198, 34, -18), (116, 206, 36, -8), (172, 206, 36, 8), (204, 198, 34, 18)],
    }[kind]
    for x, y, n, lean in spots:
        bx = x + lean
        out += shape(f'M{x - 10},{y}L{bx - 9},{y + n - 10}L{bx + 9},{y + n - 10}L{x + 10},{y}Z', mix(FACE, '#D9B99A', .35), 2.8)
        out += shape(f'M{bx - 10},{y + n - 12}Q{bx - 12},{y + n} {bx - 8},{y + n + 1}L{bx + 8},{y + n + 1}Q{bx + 12},{y + n} {bx + 10},{y + n - 12}Z', '#8A6A55', 2.8)
    return out


def curls(wool, ink):
    """Little hand-drawn spirals all over the fleece."""
    out = ''
    for x, y, r, f in [(72, 108, 12, 1), (64, 146, 11, 1), (84, 180, 11, 1), (216, 108, 12, -1), (224, 146, 11, -1),
                       (204, 180, 11, -1), (102, 78, 11, 1), (186, 78, 11, -1), (118, 206, 9, 1), (170, 206, 9, -1)]:
        out += path(f'M{x - r * f},{y}a{r},{r} 0 1 {1 if f > 0 else 0} {r * f},{r}a{r * .6},{r * .6} 0 0 {0 if f < 0 else 1} {-r * .55 * f},{-r * .8}', stroke=ink, sw=2.6, op=.75)
    return g(out, 'pencil')


def face(look, eyes, mouth, ears):
    cx, cy, dx = 144, 148, look * 9
    s = ''
    for side in (-1, 1):  # floppy ears
        ex, ey = cx + side * 44, cy - 14
        d = f'M{ex},{ey - 10}C{ex + side * 26},{ey - 20} {ex + side * 46},{ey + 4} {ex + side * 38},{ey + 24}C{ex + side * 24},{ey + 30} {ex + side * 6},{ey + 20} {ex},{ey + 10}Z'
        inner = f'M{ex + side * 8},{ey}C{ex + side * 22},{ey - 6} {ex + side * 34},{ey + 6} {ex + side * 30},{ey + 18}C{ex + side * 20},{ey + 18} {ex + side * 10},{ey + 10} {ex + side * 8},{ey}Z'
        s += f'<g transform="rotate({side * ears} {ex} {ey})">{shape(d, FACE, 3, wash="washS")}{g(path(inner, EAR), "wash")}</g>'
    head = f'M{cx},{cy - 46}C{cx + 36},{cy - 46} {cx + 52},{cy - 18} {cx + 48},{cy + 10}C{cx + 44},{cy + 36} {cx + 22},{cy + 46} {cx},{cy + 46}C{cx - 22},{cy + 46} {cx - 44},{cy + 36} {cx - 48},{cy + 10}C{cx - 52},{cy - 18} {cx - 36},{cy - 46} {cx},{cy - 46}Z'
    s += shape(head, FACE, 3.4, wash='washS')
    for side in (-1, 1):
        s += g(ell(cx + dx + side * 33, cy + 16, 11, 7.5, '#F29A96', op=.62), 'blurS')
        x, y = cx + dx + side * 21, cy - 2
        dark = '#4A352B'
        if eyes in ('open', 'wide'):
            r = 1.18 if eyes == 'wide' else 1
            s += ell(x, y, 10.5 * r, 13.5 * r, dark)
            s += ell(x + look * 3 - 3, y - 5, 4.3 * r, 5 * r, '#FFFFFF') + ell(x + look * 3 + 4, y + 5, 2.2, 2.4, '#FFFFFF', op=.85)
            s += path(f'M{x + side * 8},{y - 11}l{side * 6},-5M{x + side * 11},{y - 6}l{side * 6},-2', stroke=dark, sw=2.2)
        elif eyes == 'happy':
            s += path(f'M{x - 11},{y + 5}Q{x},{y - 13} {x + 11},{y + 5}', stroke=dark, sw=4.4)
        else:
            dip = 10 if eyes == 'sleep' else 8
            s += path(f'M{x - 11},{y + 1}Q{x},{y + dip} {x + 11},{y + 1}M{x + side * 9},{y + 4}l{side * 5},4', stroke=dark, sw=3.8)
    nx, ny = cx + dx * 1.15, cy + 15
    s += path(f'M{nx - 8},{ny - 3}Q{nx},{ny - 8} {nx + 8},{ny - 3}Q{nx + 5},{ny + 6} {nx},{ny + 7}Q{nx - 5},{ny + 6} {nx - 8},{ny - 3}Z', '#EE8E92', INK, 2)
    m = ny + 8
    if mouth == 'open':
        s += path(f'M{nx - 12},{m + 2}Q{nx},{m + 7} {nx + 12},{m + 2}Q{nx + 8},{m + 18} {nx},{m + 18}Q{nx - 8},{m + 18} {nx - 12},{m + 2}Z', '#B4545C', INK, 2.4) + ell(nx, m + 14, 5, 3, '#F3A0A0')
    elif mouth == 'o':
        s += ell(nx, m + 8, 5.5, 7, '#B4545C', INK, 2.4)
    else:
        k = 5 if mouth == 'sleep' else 8
        s += path(f'M{nx},{m - 1}v4M{nx - 12},{m + 2}Q{nx - 6},{m + 2 + k} {nx},{m + 3}Q{nx + 6},{m + 2 + k} {nx + 12},{m + 2}', stroke=INK, sw=2.8)
    return s


def sheep(color, look=0, eyes='open', mouth='smile', legs_='stand', ears=0, sx=1.0, sy=1.0, zzz=False, sparkle=False):
    wool, clip_kind = COLORS[color]
    white = color == 'white'
    deep = mix(wool, '#B09C86', .55) if white else mix(wool, '#6B4A5A', .34)
    light = mix(wool, '#FFFFFF', .5)
    body_d = cloud(144, 134, 93, 73, 13, phase=-1.57 + .2416)
    tuft_d = cloud(144, 98, 42, 18, 9, phase=-1.57)
    s = legs(legs_, wool)
    s += shape(body_d, wool, 4)
    s += f'<clipPath id="fleece"><path d="{body_d}"/></clipPath><g clip-path="url(#fleece)">'
    s += g(ell(144, 196, 84, 20, deep, op=.34), 'blur') + g(ell(112, 86, 46, 20, light, op=.8), 'blur')
    s += hatch(60, 168, 232, 206, 8, deep, op=.85, sw=2) + hatch(196, 96, 238, 176, 8, deep, op=.6, sw=1.8) + '</g>'
    s += outline(body_d, 4)
    s += curls(wool, deep)
    s += face(look, eyes, mouth, ears)
    s += shape(tuft_d, mix(wool, '#FFFFFF', .14), 3.4)
    s += g(path('M118,100a9,9 0 1 1 9,9M142,94a9,9 0 1 1 9,9M164,102a8,8 0 1 1 8,7', stroke=deep, sw=2.4, op=.75), 'pencil')
    s += clip(clip_kind, 180, 92)
    out = f'<g transform="translate(144 246) scale({sx} {sy}) translate(-144 -246)">{s}</g>'
    if zzz:
        out += path('M226,50h16l-16,18h16M250,24h12l-12,13h12', stroke='#7C8FB0', sw=4)
    if sparkle:
        out += ''.join(path(f'M{x},{y - 11}Q{x},{y} {x + 11},{y}Q{x},{y} {x},{y + 11}Q{x},{y} {x - 11},{y}Q{x},{y} {x},{y - 11}Z', '#F7D36B', '#C99A3C', 1.6) for x, y in [(38, 52), (250, 44), (262, 92)])
    return out


def shy_sheep():
    """The mystery sheep: same body in undyed paper wool, hiding its face behind a question mark."""
    wool, deep = '#D8CBB6', '#9C8A72'
    body_d, tuft_d = cloud(144, 134, 93, 73, 13, phase=-1.57 + .2416), cloud(144, 98, 42, 18, 9, phase=-1.57)
    s = legs('stand', wool) + shape(body_d, wool, 4)
    s += f'<clipPath id="fleece"><path d="{body_d}"/></clipPath><g clip-path="url(#fleece)">'
    s += hatch(50, 70, 240, 206, 9, deep, op=.6, sw=2) + g(ell(144, 196, 84, 20, deep, op=.34), 'blur') + '</g>'
    s += outline(body_d, 4) + curls(wool, deep)
    s += g(ell(144, 146, 47, 47, '#FFF6E4', INK, 3.4), 'washS')
    s += g(path('M127,134C126,112 164,110 163,133C162,148 145,147 145,160', stroke='#8A6A55', sw=11), 'pencil')
    s += ell(145, 176, 6.5, 6.5, '#8A6A55') + shape(tuft_d, mix(wool, '#FFFFFF', .2), 3.4)
    return add_paper(render(s, W, H), .07, seed=4)


def sheet(color):
    img = Image.new('RGBA', (W * 4, H * 4))
    for i, pose in enumerate(POSES):
        p = dict(pose)
        if 'legs' in p:
            p['legs_'] = p.pop('legs')
        img.paste(render(sheep(color, **p), W, H), (W * (i % 4), H * (i // 4)))
    return add_paper(img, .07, seed=4)

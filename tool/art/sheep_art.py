"""What every sheep has in common: colours, hair clips and poses. Drawn by game_art.py and home_art.py."""
import math

from sketch import INK, ell, flower, g, path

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

"""Interface icons, all drawn with the same loose pencil line on a 128 px sheet."""
import math

from sketch import INK, cloud, ell, flower, g, leaf, path, shape


def _line(d, sw=11, c=INK):
    return g(path(d, stroke=c, sw=sw), 'pencil')


def _star(fill):
    d = 'M' + 'L'.join(f'{64 + r * math.sin(i * math.pi / 5):.1f},{68 - r * math.cos(i * math.pi / 5):.1f}'
                       for i in range(10) for r in [54 if i % 2 == 0 else 25]) + 'Z'
    return shape(d, fill, 5)


def _gear():
    s = ''.join(f'<g transform="rotate({a} 64 64)">{shape("M52,30L55,8h18L76,30Z", "#D2AC7F", 5)}</g>' for a in range(0, 360, 45))
    return s + g(ell(64, 64, 39, 39, '#D2AC7F'), 'wash') + g(ell(64, 64, 39, 39, 'none', INK, 5), 'pencil') + ell(64, 64, 15, 15, '#FFF4DF', INK, 5)


SPEAKER = shape('M14,48h24L66,22v84L38,80H14Z', '#A8BF8B', 5)
NOTE = shape('M42,92a17,14 0 1 1 -8,-12V24L100,12V80a17,14 0 1 1 -8,-12V36L42,46Z', '#B9A1D9', 5)
PHONE = shape('M42,14h44q8,0 8,8v84q0,8 -8,8H42q-8,0 -8,-8V22q0,-8 8,-8Z', '#96C6E7', 5)
SLASH = _line('M16,112L112,16', 13, '#C9615A')

ICONS = {
    'undo': lambda: _line('M30,54H78A27,27 0 0 1 78,108H46M50,28L24,54L50,80'),
    'restart': lambda: _line('M100,64A37,37 0 1 1 87,36M92,10V40H62'),
    'hint': lambda: shape('M46,88C44,74 26,66 26,44A38,36 0 0 1 102,44C102,66 84,74 82,88Z', '#FBDD8A', 5)
        + shape('M47,90h34v14q-17,14 -34,0Z', '#D2AC7F', 5) + _line('M52,50l8,10l8,-10l8,10M60,62v22M70,62v22', 4),
    'shuffle': lambda: _line('M12,38H34C62,38 64,92 94,92H112M12,92H34C62,92 64,38 94,38H112M98,22L114,38L98,54M98,76L114,92L98,108', 9),
    'add_hedge': lambda: shape(cloud(54, 70, 40, 44, 10), '#8BAF73', 5, '#466B44')
        + ''.join(leaf(x, y, a, 19, c) for x, y, a, c in [(34, 58, 30, '#A8BF8B'), (52, 92, -40, '#B5CF91'), (30, 84, 10, '#739B62'), (50, 44, 60, '#B5CF91')])
        + ell(92, 36, 27, 27, '#FFFDF4', INK, 5) + path('M92,22v28M78,36h28', stroke='#5F8955', sw=9),
    'settings': _gear,
    'home': lambda: shape('M26,58V110H102V58L64,24Z', '#FBE6D0', 5) + shape('M64,10L118,62L106,72L64,32L22,72L10,62Z', '#D98B84', 5) + shape('M52,110V78q12,-14 24,0V110Z', '#B08A60', 5),
    'play': lambda: shape('M38,20Q32,18 32,26V102Q32,110 39,106L104,70Q111,64 104,58Z', '#FFF4DF', 6),
    'next': lambda: _line('M24,64H100M68,30L102,64L68,98', 12),
    'back': lambda: _line('M104,64H28M60,30L26,64L60,98', 12),
    'close': lambda: _line('M32,32L96,96M96,32L32,96', 13),
    'map': lambda: shape('M12,30L46,16L82,30L116,16V98L82,112L46,98L12,112Z', '#FBE6D0', 5) + _line('M46,18V96M82,32V110', 4) + _line('M24,84q14,-22 34,-12t40,-26', 5, '#5F8955'),
    'garden': lambda: _line('M64,118V66', 8, '#5F8955') + leaf(64, 104, -30, 42, '#8BAF73') + leaf(64, 100, 210, 42, '#A8BF8B') + flower(64, 42, 36, '#F7C3CE', sw=4),
    'lock': lambda: _line('M40,58V40a24,24 0 0 1 48,0V58', 9) + shape('M26,56H102V112H26Z', '#D2AC7F', 5) + ell(64, 80, 8, 8, INK) + path('M64,80v16', stroke=INK, sw=7),
    'star': lambda: _star('#FBD36B'), 'star_empty': lambda: _star('#E9DDC6'),
    'coin': lambda: g(ell(64, 64, 52, 52, '#F8D06A'), 'wash') + g(ell(64, 64, 52, 52, 'none', INK, 5) + ell(64, 64, 40, 40, 'none', '#B98A34', 3), 'pencil') + flower(64, 64, 27, '#FFF1C2', '#E8963A', sw=3),
    'sound_on': lambda: SPEAKER + _line('M82,46q14,18 0,36M98,32q26,32 0,64', 8), 'sound_off': lambda: SPEAKER + SLASH,
    'music_on': lambda: NOTE, 'music_off': lambda: NOTE + SLASH,
    'haptics_on': lambda: PHONE + _line('M20,44q-12,20 0,40M108,44q12,20 0,40', 7), 'haptics_off': lambda: PHONE + SLASH,
    'timer': lambda: shape('M52,8h24v12H52Z', '#D2AC7F', 5) + g(ell(64, 70, 47, 47, '#FFFDF4'), 'washS') + g(ell(64, 70, 47, 47, 'none', INK, 6), 'pencil') + _line('M64,44V72L82,84', 8, '#C9615A'),
    'check': lambda: ell(64, 64, 54, 54, '#FFFDF4', INK, 5) + path('M36,66L56,88L94,42', stroke='#5F8955', sw=15),
    'cross': lambda: ell(64, 64, 54, 54, '#FFFDF4', INK, 5) + path('M42,42L86,86M86,42L42,86', stroke='#C9615A', sw=15),
    'hand': lambda: shape('M46,14q10,-6 16,6V56q8,-8 15,0q8,-6 14,2q10,-4 13,6V90q0,28 -32,28H62Q50,118 42,104L20,74q0,-14 14,-10L46,74Z', '#FBE6D0', 5) + _line('M62,58v14M77,58v14M91,60v12', 4),
}

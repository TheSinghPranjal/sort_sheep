#!/usr/bin/env python3
"""Draws the pencil-and-watercolour images; see also world_art.py, game_art.py and home_art.py. Usage: python3 tool/art/generate_art.py [scenery|icons|app]"""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import garden_art
import icon_art
from sketch import render

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/images'


def save(img, name, quality=90):
    file = OUT / f'{name}.webp'
    file.parent.mkdir(parents=True, exist_ok=True)
    img.save(file, quality=quality, method=6)


def scenery():
    save(garden_art.garden(1080, 2160), 'backgrounds/garden_portrait', 82)
    save(garden_art.garden(2160, 1200, 5), 'backgrounds/garden_landscape', 82)
    save(garden_art.paper(), 'backgrounds/paper', 85)


def icons():
    for name, draw in icon_art.ICONS.items():
        save(render(draw(), 128, 128), f'icons/{name}')


def app():
    """Launcher icons for Android and iOS, cut from app_icon.png at their existing sizes.

    The artwork is a rounded square on black, so the black is replaced: by more of
    the yellow border on iOS (which allows no transparency), by nothing on Android.
    """
    art = Image.open(Path(__file__).with_name('app_icon.png')).convert('RGB')
    trim = 6  # the outermost pixels fade to black
    art = art.crop((trim, trim, art.width - trim, art.height - trim))
    size, radius, inset = art.width, round(art.width * .258), 8

    square = art.copy()
    source, target = art.load(), square.load()
    for y in range(radius):
        for x in range(radius):
            away = math.hypot(radius - x, radius - y)
            if away <= radius - inset:
                continue
            # Stretch the colour just inside the arc outwards.
            k = (radius - inset) / away
            sx, sy = round(radius - (radius - x) * k), round(radius - (radius - y) * k)
            for flip_x in (False, True):
                for flip_y in (False, True):
                    put = (size - 1 - x if flip_x else x, size - 1 - y if flip_y else y)
                    get = (size - 1 - sx if flip_x else sx, size - 1 - sy if flip_y else sy)
                    target[put] = source[get]

    mask = Image.new('L', (size * 2, size * 2))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size * 2 - 1, size * 2 - 1), radius * 2, fill=255)
    rounded = square.convert('RGBA')
    rounded.putalpha(mask.resize((size, size), Image.LANCZOS))

    ios = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    for i in json.loads((ios / 'Contents.json').read_text())['images']:
        if 'filename' in i:
            file = ios / i['filename']
            square.resize(Image.open(file).size, Image.LANCZOS).save(file)

    for file in (ROOT / 'android/app/src/main/res').glob('mipmap-*/ic_launcher.png'):
        legacy = Image.open(file).size
        rounded.resize(legacy, Image.LANCZOS).save(file)
        # Adaptive layer: 108dp against the legacy 48dp. At 60dp the whole picture
        # fits inside the 72dp circle that the roundest launchers cut out.
        layer = Image.new('RGBA', (legacy[0] * 108 // 48,) * 2)
        inner = legacy[0] * 60 // 48
        layer.alpha_composite(rounded.resize((inner, inner), Image.LANCZOS), ((layer.width - inner) // 2,) * 2)
        layer.save(file.with_name('ic_launcher_foreground.png'))


if __name__ == '__main__':
    for step in sys.argv[1:] or ['scenery', 'icons', 'app']:
        globals()[step]()
        print('drew', step)

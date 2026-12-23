# Asset inventory

Style: bright and glossy, with saturated gradients, soft highlights and dark brown outlines. Only `images/backgrounds` and `images/icons`,
no longer shown in the game, are in the earlier pencil-and-watercolour style.
All images are WebP with alpha except backgrounds. Rebuild the earlier set: `python3 tool/art/generate_art.py`
(needs Pillow, numpy and `rsvg-convert`).
The home screen set is in `images/home`: `python3 tool/art/home_art.py`. Audio: `python3 tool/audio/generate_audio.py` (needs numpy).
The puzzle screen (sheep, hedges, most of `images/game`, four of the effects): `python3 tool/art/game_art.py`
The level map, garden decorations, butterflies and card icons: `python3 tool/art/world_art.py`

| Asset | Size (px) | Alpha | Notes |
|---|---|---|---|
| `images/sheep/<color>.webp` x13 | 1152 x 1024 | yes | 4 x 4 grid of 288 x 256 frames, same pose order for all colours |
| `images/sheep/shy.webp` | 288 x 256 | yes | mystery sheep, one frame, gives no colour away |
| `images/hedges/pen_back_<n>.webp` x5 | 440 x 980 + 190 per sheep over 4 | yes | for 4, 5, 6, 8 and 10 sheep; interior, floor, contact shadow |
| `images/hedges/pen_front_<n>.webp` x5 | as above | yes | side walls and curved base, drawn over the sheep |
| `images/game/garden_portrait.webp`, `garden_landscape.webp` | 1080 x 2160, 2160 x 1200 | no | puzzle backdrop |
| `images/game/corner.webp`, `plaque.webp` | 340 x 280, 80 x 128 | yes | bottom corner planting; leaves around the level sign |
| `images/game/lawn.webp` | 1120 x 1248 | no | level map grass, tiles both ways |
| `images/game/map_top.webp`, `map_bush.webp` | 2160 x 400, 220 x 150 | yes | top of the level map; beside each tier title |
| `images/game/icon_*.webp` | 128 x 128 | yes | icons outside the home screen |
| `images/hedges/gate.webp` | 300 x 170 | yes | hinge on the left edge |
| `images/hedges/arch.webp` | 440 x 220 | yes | flowering branches that grow when a pen closes |
| `images/hedges/badge.webp` | 128 x 128 | yes | completion rosette |
| `images/backgrounds/garden_portrait.webp` | 1080 x 2160 | no | unused |
| `images/backgrounds/garden_landscape.webp` | 2160 x 1200 | no | unused |
| `images/backgrounds/paper.webp` | 512 x 512 | no | tiling paper, unused |
| `images/decorations/*.webp` x8 | up to 420 x 420 | yes | unlockable garden items |
| `images/effects/*.webp` | 96 x 96 | yes | heart, leaf, petal, butterfly, flower |
| `images/icons/*.webp` | 128 x 128 | yes | earlier interface icons, unused |
| `images/home/garden_portrait.webp`, `garden_landscape.webp` | 1080 x 2340, 2160 x 1200 | no | home backdrop, sign posts included |
| `images/home/sign.webp` | 1160 x 470 | yes | title sign, lettering included |
| `images/home/corner.webp`, `meadow.webp` | 380 x 400, 720 x 180 | yes | bottom corner planting; flowers and stones by the flock |
| `images/home/icon_*.webp` | 128 x 128 | yes | home screen icons |
| `images/home/sheep/<color>.webp` x5 | 1440 x 1280 | yes | same grid as above, only frames 0-3, 11 and 12 drawn |

## Sheep frames
0 idle, 1 blink, 2 lookLeft, 3 lookRight, 4 happy, 5 surprised, 6 selected, 7 hopStart,
8 midAir, 9 landing, 10 bouncing, 11 sleeping, 12 celebrating. 13-15 are unused.

Every colour also wears a different little hair clip, so similar colours stay readable for colour-blind players.

## Audio
Synthesised from scratch, mono 16-bit WAV: bleat, hop, land, rustle, gate_open, gate_close, bloom, click, invalid, win, and the `garden_theme` loop.

## Fonts
Open-licensed (SIL OFL) from Google Fonts; licence texts sit beside the font files.

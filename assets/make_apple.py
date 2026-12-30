"""Isolate Mike's original GB Studio apple, retaining its exact silhouette."""
from pathlib import Path
from PIL import Image

root = Path(__file__).parent
source = Image.open(root / 'source' / 'Items.png').convert('RGBA')
apple = source.crop((32, 0, 48, 16))
background = (101, 255, 0, 255)
outline = (0, 0, 0, 255)
shade = (106, 190, 48, 255)
highlight = (224, 248, 207, 255)
palettes = {
    'red': ('#d97468', '#af4d52'),
    'gold': ('#eed28d', '#c39150'),
    'green': ('#b8d690', '#76a773'),
}
for name, (light, dark) in palettes.items():
    dest = Image.new('RGBA', (16, 16))
    def rgba(h):
        return tuple(bytes.fromhex(h.lstrip('#'))) + (255,)
    for y in range(16):
        for x in range(16):
            p = apple.getpixel((x, y))
            if p == background:
                continue
            if p == outline:
                value = rgba('#344c50')
            elif y <= 5:
                value = rgba('#6c9f72')
            elif p == highlight:
                value = rgba(light)
            elif p == shade:
                value = rgba(dark)
            else:
                raise ValueError(p)
            dest.putpixel((x, y), value)
    dest.save(root / f'apple_{name}.png')

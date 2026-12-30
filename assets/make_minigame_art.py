"""Prepare the CC0 summer scenery from GrafxKid's supplied tile sheet."""
from pathlib import Path
from PIL import Image
P=Path(__file__).parent
sheet=Image.open(P/'source'/'Seasonal_Platformer_Tiles.png').convert('RGBA')
key=(253,77,211,255)
# Extend the solid top sky by 16 pixels, preserving the landscape at 2x scale.
# The dark green foreground stays below the play area; the bush sits on the
# brighter part of the landscape for readability.
land=sheet.crop((16,16,176,144))
background=Image.new('RGBA',(160,144),land.getpixel((0,0)))
background.alpha_composite(land,(0,16))
assert key not in background.getdata()
background.save(P/'minigame_summer.png')
# Join the landscape to its reflection so every edge matches when repeating.
from PIL import ImageOps
loop = Image.new('RGBA',(320,144))
loop.alpha_composite(background,(0,0))
loop.alpha_composite(ImageOps.mirror(background),(160,0))
loop.save(P/'minigame_summer_loop.png')
# Build a continuous ground strip, using the central grass and dirt tiles.
grass=sheet.crop((184,112,200,128))
dirt=sheet.crop((184,128,200,144))
floor=Image.new('RGBA',(160,18))
for x in range(0,160,16):
    floor.alpha_composite(grass,(x,0))
    floor.alpha_composite(dirt.crop((0,0,16,2)),(x,16))
assert key not in floor.getdata()
floor.save(P/'minigame_ground.png')
bush=sheet.crop((208,80,224,96))
for y in range(bush.height):
    for x in range(bush.width):
        if bush.getpixel((x,y))==key:
            bush.putpixel((x,y),(0,0,0,0))
bush=bush.crop(bush.getbbox())
bush.save(P/'minigame_bush.png')

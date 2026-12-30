from PIL import Image, ImageDraw
from pathlib import Path
P=Path(__file__).parent
# Simple original low-resolution placeholder creatures. All have the same
# canvas so room and minigame hit boxes remain identical.
for species in ('liger','dino'):
 for mode in ('idle','blink','happy','side','back','eat','sleep'):
  im=Image.new('RGBA',(24,26)); d=ImageDraw.Draw(im)
  outline='#344952'
  def p(pts,c): d.polygon(pts,fill=c)
  def r(box,c): d.rectangle(box,fill=c)
  if species=='liger':
   body='#d99457'; dark='#ac644a'; light='#fff0bb'
   if mode=='sleep':
    p([(2,17),(6,13),(17,13),(22,17),(22,22),(18,24),(4,24),(1,21)],outline)
    p([(3,18),(7,14),(17,14),(21,18),(21,21),(17,23),(5,23),(2,21)],body)
    r((5,17,7,19),dark);r((11,15,13,17),dark);r((16,19,20,21),light);r((17,18,19,18),outline)
   else:
    p([(3,4),(7,2),(10,5),(14,5),(17,2),(21,4),(21,9),(23,13),(23,21),(19,24),(4,24),(1,21),(1,13),(3,9)],outline)
    p([(4,5),(7,3),(10,6),(14,6),(17,3),(20,5),(20,10),(22,13),(22,20),(18,23),(5,23),(2,20),(2,13),(4,10)],body)
    r((5,5,7,7),light);r((17,5,19,7),light);r((10,7,13,9),dark)
    r((3,13,5,14),dark);r((19,13,21,14),dark);r((3,18,5,19),dark);r((19,18,21,19),dark)
    if mode=='back':
     r((10,13,13,20),dark);r((8,21,15,22),light)
    else:
     r((7,15,16,21),light)
     r((6,12,8,12 if mode=='blink' else 14),outline);r((15,12,17,12 if mode=='blink' else 14),outline)
     r((11,15,12,16),dark)
     if mode in ('happy','eat'):r((10,18,13,19),outline)
     elif mode=='side':r((7,12,9,12),outline);r((15,12,18,12),outline)
     else:r((10,18,13,18),outline)
  else:
   body='#83ba86'; dark='#4f8b71'; light='#e6ecb5'
   if mode=='sleep':
    p([(1,20),(4,15),(9,14),(11,10),(19,10),(23,15),(22,21),(18,24),(4,24)],outline)
    p([(2,20),(5,16),(10,15),(12,11),(18,11),(22,15),(21,21),(17,23),(5,23)],body)
    r((14,17,20,21),light);r((17,16,19,16),outline)
   else:
    p([(1,16),(4,14),(5,9),(7,6),(8,2),(11,2),(13,5),(18,5),(22,9),(23,15),(20,19),(21,23),(17,25),(5,25),(2,22)],outline)
    p([(2,17),(5,15),(6,9),(8,7),(9,3),(10,3),(12,6),(18,6),(21,9),(22,15),(19,19),(20,23),(16,24),(6,24),(3,22)],body)
    r((5,13,7,15),dark);r((3,17,5,19),dark);r((10,7,13,8),dark);r((9,17,17,22),light)
    if mode=='back':r((9,12,12,20),dark);r((6,19,9,22),body)
    else:
     r((14,9,16,9 if mode=='blink' else 11),outline)
     r((19,12,20,13),outline)
     if mode=='side':r((13,9,17,9),outline)
     if mode in ('happy','eat'):r((16,15,20,16),outline)
     else:r((16,15,19,15),outline)
  im.save(P/f'{species}_{mode}.png')
im=Image.new('RGBA',(24,26)); d=ImageDraw.Draw(im)
d.polygon([(8,2),(15,2),(19,5),(22,13),(22,20),(19,24),(5,24),(2,20),(2,13),(5,5)],fill='#354952')
d.polygon([(8,3),(15,3),(18,6),(21,13),(21,19),(18,23),(6,23),(3,19),(3,13),(6,6)],fill='#f6e6b7')
for box in [(7,8,10,11),(15,13,18,16),(8,18,11,20)]: d.rectangle(box,fill='#91b9ae')
im.save(P/'egg.png')

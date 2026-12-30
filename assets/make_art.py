"""Original 32px sprite art. Three silhouettes, three sizes and three palettes.
All frames share a ground anchor at (16, 30). Re-run with Pillow if editing."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
P=Path(__file__).parent
OUT=P/'buddies'
INK='#33394f'
PALETTES={
'bumble':[('Honey','#e9bd79','#b37d58','#fff0c5','#d68f9e'),('Snow','#e1e5e4','#a4b4c9','#fff9eb','#d79bb3'),('Cocoa','#b88a79','#77576b','#ead1b2','#d8a0a4')],
'liger':[('Amber','#e5a45e','#a7624d','#fff0bc','#d78e7c'),('Frost','#c9dce8','#748ba6','#f5f1e9','#a699be'),('Dusk','#8c8da9','#494e78','#e1d7c4','#c899b7')],
'dino':[('Leaf','#83bf8d','#448e77','#e4e9a1','#e9a96e'),('Ember','#dc8f73','#a45765','#ffdda8','#ecc361'),('Tide','#7eb9cc','#487b9d','#d6eddb','#a99ad2')]}
STAGES=['small','medium','adult']
MODES=['idle','blink','happy','side','back','eat','sleep']
def make(species,stage,variant,mode):
 name,body,shade,light,accent=PALETTES[species][variant]
 # Make the three growth stages from specifically authored silhouettes:
 # variable ear / mane / plate shapes, head/body proportions and limb placement.
 native=Image.new('RGBA',(32,32)); d=ImageDraw.Draw(native)
 def poly(points,c): d.polygon(points,fill=c)
 def box(coords,c): d.rectangle(coords,fill=c)
 def shape(points,inside,c=body): poly(points,INK);poly(inside,c)
 def ellipse(bounds,c):d.ellipse(bounds,fill=c)
 adult=stage=='adult'; medium=stage=='medium'
 # Design adult at full scale; younger silhouettes are redrawn with
 # proportionally larger heads and shortened limbs, then pixel-scaled.
 if mode=='sleep':
  if species=='bumble':
   shape([(2,22),(4,18),(11,17),(15,13),(19,13),(22,16),(27,15),(29,17),(27,21),(30,24),(29,28),(25,30),(5,30),(2,27)],[(3,23),(5,19),(12,18),(16,14),(19,14),(22,17),(27,16),(28,17),(25,21),(29,24),(28,27),(24,29),(6,29),(3,27)])
   poly([(18,15),(23,17),(27,17),(24,19),(19,18)],accent)
   box((7,23,16,27),light);box((22,24,26,24),INK);box((28,25,29,25),accent)
  elif species=='liger':
   shape([(1,25),(4,20),(8,19),(11,15),(13,12),(16,14),(22,14),(25,12),(28,16),(28,20),(31,24),(30,29),(5,30),(1,28)],[(2,25),(5,21),(9,20),(12,16),(13,14),(16,15),(22,15),(25,14),(27,16),(27,21),(30,24),(29,28),(5,29),(2,27)])
   box((6,22,8,26),shade);box((13,19,15,22),shade);box((21,24,29,27),light);box((23,23,26,23),INK)
  else:
   shape([(1,26),(6,23),(8,20),(9,16),(13,16),(14,12),(22,12),(26,16),(30,18),(31,25),(27,29),(7,30),(2,28)],[(2,26),(7,24),(9,21),(10,17),(14,17),(15,13),(22,13),(25,17),(29,19),(30,25),(26,28),(7,29),(3,28)])
   poly([(9,20),(11,15),(14,17),(15,20)],accent);box((19,21,28,25),light);box((23,19,26,19),INK)
 elif species=='bumble':
  # Long, expressive ears with a slight tilt, cheeks, feet and fluffy tail.
  ear=1 if adult else (3 if medium else 6)
  shape([(3,21),(5,16),(6,12),(4,ear+2),(5,ear),(9,ear),(12,ear+3),(13,10),(17,10),(19,ear+1),(22,ear),(25,ear+2),(25,11),(27,16),(30,20),(30,25),(27,29),(24,29),(22,31),(8,31),(6,29),(3,28),(2,25)],
        [(4,21),(6,16),(7,12),(5,ear+2),(6,ear+1),(8,ear+1),(11,ear+4),(12,11),(18,11),(20,ear+2),(22,ear+1),(24,ear+3),(24,11),(26,17),(29,21),(29,25),(26,28),(23,28),(21,30),(9,30),(7,28),(4,27),(3,25)])
  poly([(6,ear+3),(8,ear+2),(10,ear+5),(10,11),(8,11)],accent)
  poly([(21,ear+3),(23,ear+3),(23,11),(20,11)],accent)
  ellipse((7,17,25,28),light); box((4,26,7,27),shade);box((24,26,27,27),shade)
  if adult:poly([(3,20),(6,17),(7,21),(5,24)],light);poly([(25,18),(28,20),(27,24),(24,22)],light)
  if mode=='back':ellipse((11,23,21,29),shade);ellipse((12,22,20,28),light);box((9,14,22,19),body)
  else:
   if mode=='blink':box((9,18,12,18),INK);box((20,18,23,18),INK)
   elif mode=='side':box((10,17,13,18),INK);box((22,17,25,19),INK);box((24,17,24,17),light)
   else:box((9,16,12,19),INK);box((20,16,23,19),INK);box((9,16,9,16),light);box((20,16,20,16),light)
   box((7,21,9,22),accent);box((22,21,24,22),accent);box((15,21,16,22),accent)
   if mode in ('happy','eat'):box((14,23,17,24),INK);box((15,24,16,24),accent)
   else:box((14,23,17,23),INK)
 elif species=='liger':
  # Adult has a cheek ruff and curved tail; cub has a rounder forehead.
  shape([(3,8),(4,4),(8,3),(12,7),(20,7),(24,3),(28,4),(29,9),(27,12),(30,17),(31,25),(27,29),(22,29),(20,31),(8,31),(5,29),(2,29),(1,23),(2,16),(5,12)],
        [(4,8),(5,5),(8,4),(12,8),(20,8),(24,4),(27,5),(28,9),(26,12),(29,17),(30,24),(26,28),(21,28),(19,30),(9,30),(6,28),(3,28),(2,23),(3,17),(6,12)])
  box((6,6,8,8),accent);box((24,6,26,8),accent)
  ellipse((6,13,26,29),light);poly([(12,9),(19,9),(17,13),(14,13)],shade)
  for x in (4,25):box((x,13,x+2,14),shade);box((x,20,x+2,21),shade)
  if adult:
   poly([(2,14),(6,12),(7,17),(5,22),(7,27),(3,26)],shade)
   poly([(26,12),(30,17),(29,25),(25,27),(24,22),(26,18)],shade)
   poly([(10,26),(16,30),(22,26),(20,29),(12,29)],body)
  elif medium:box((3,23,5,25),shade);box((26,23,28,25),shade)
  if mode=='back':
   box((6,13,25,23),body);poly([(12,14),(19,14),(17,21),(14,21)],shade);box((12,24,20,27),shade);box((15,28,18,29),light)
  else:
   box((10,17,13,17 if mode=='blink' else 20),INK);box((20,17,23,17 if mode=='blink' else 20),INK)
   if mode=='side':box((11,16,14,17),INK);box((21,16,24,17),INK)
   elif mode!='blink':box((10,17,10,17),light);box((20,17,20,17),light)
   box((15,21,17,22),accent);box((14,24,19,24),INK)
   if mode in ('happy','eat'):box((15,24,18,26),INK);box((16,26,17,26),accent)
   box((6,21,9,21),shade);box((24,21,27,21),shade)
 else:
  # Distinct side-profile dinosaur; dorsal plates become taller with age.
  plate_h=3 if adult else (5 if medium else 7)
  shape([(0,23),(4,20),(6,17),(6,13),(9,10),(11,plate_h),(15,plate_h+1),(17,8),(23,8),(27,11),(29,15),(31,17),(31,23),(27,25),(27,29),(23,31),(17,31),(15,28),(10,28),(9,31),(4,31),(2,28)],
        [(1,23),(5,21),(7,17),(7,13),(10,11),(12,plate_h+1),(14,plate_h+2),(16,9),(23,9),(26,12),(28,16),(30,17),(30,22),(26,24),(26,28),(22,30),(18,30),(16,27),(9,27),(8,30),(5,30),(3,27)])
  poly([(7,16),(8,11),(11,8),(13,12),(11,16)],accent)
  poly([(11,plate_h+2),(13,plate_h+1),(15,9),(12,10)],accent)
  if adult:poly([(3,21),(5,15),(8,19),(6,22)],accent)
  ellipse((14,17,29,26),light);box((10,24,12,26),shade);box((5,26,7,27),shade)
  if mode=='back':
   box((13,12,25,22),body);poly([(12,13),(15,10),(18,13),(15,17)],accent);box((10,24,15,27),shade)
  else:
   box((20,12,23,12 if mode=='blink' else 15),INK)
   if mode=='side':box((19,11,24,12),INK)
   elif mode!='blink':box((20,12,20,12),light)
   box((28,18,29,19),shade)
   if mode in ('happy','eat'):box((24,21,29,23),INK);box((25,23,27,23),accent)
   else:box((22,22,28,22),INK)
  box((19,27,22,29),shade);box((6,28,8,29),shade)
 # Resize only once with nearest sampling, then anchor feet.
 if stage!='adult':
  w,h=(23,24) if stage=='small' else (28,28)
  native=native.resize((w,h),Image.Resampling.NEAREST)
  im=Image.new('RGBA',(32,32));im.alpha_composite(native,((32-w)//2,32-h));native=im
 return native
for sp in PALETTES:
 for v in range(3):
  for stage in STAGES:
   for mode in MODES:
    sprite=make(sp,stage,v,mode)
    sprite.save(OUT/f'{sp}_{v}_{stage}_{mode}.png')
    sprite.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(OUT/f'{sp}_{v}_{stage}_{mode}_left.png')
# Contact sheet: nine appearances, each with three growth stages.
sheet=Image.new('RGB',(720,752),'#f2e9cf');d=ImageDraw.Draw(sheet)
font=ImageFont.load_default(size=18);small=ImageFont.load_default(size=13)
d.text((20,14),'MYFT-TAMAGO · Buddy palette & growth sheet',fill=INK,font=font)
for i,(sp,pals) in enumerate(PALETTES.items()):
 for j,(name,*_) in enumerate(pals):
  x=20+j*232;y=57+i*230
  d.rounded_rectangle((x,y,x+216,y+208),radius=7,fill='#e3dac1',outline='#b0bba6')
  d.text((x+12,y+12),f'{sp.title()} · {name}',font=font,fill=INK)
  for k,stage in enumerate(STAGES):
   spr=make(sp,stage,j,'idle').resize((64,64),Image.Resampling.NEAREST)
   sheet.paste(spr,(x+8+k*69,y+68),spr)
   d.text((x+9+k*69,y+135),stage.title(),font=small,fill=INK)
sheet.save(P/'buddy_palette_preview.png')

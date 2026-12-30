from PIL import Image, ImageDraw
from pathlib import Path
P=Path(__file__).parent
# Original, deliberately limited-color placeholder pixel illustrations.
im=Image.new('RGB',(160,132),'#e5d8ad'); d=ImageDraw.Draw(im)
def r(box,fill,outline=None): d.rectangle(box,fill=fill,outline=outline)
def p(points,fill): d.polygon(points,fill=fill)
r((0,0,159,55),'#a2c5ac')
for x in range(0,160,10): r((x,0,x+1,55),'#b8d4bd')
r((0,53,159,59),'#587e76');r((0,56,159,57),'#e3ebc7')
r((0,60,159,131),'#d9aa78')
for y in range(60,132,12):
    r((0,y,159,y),'#b78161')
    for x in range((y%24)*2,160,32): r((x,y,x,y+11),'#bd8e6a')
# window
r((62,6,98,40),'#395d62'); r((65,9,95,36),'#91cfe1')
p([(65,32),(75,20),(83,32),(90,23),(95,31),(95,36),(65,36)],'#75a98b')
r((79,9,81,36),'#f5e7bd'); r((65,22,95,24),'#f5e7bd')
r((59,39,101,43),'#6f5749');r((60,39,100,40),'#edd29c')
# curtains
p([(57,5),(66,5),(66,22),(61,30),(55,28)],'#c77070')
p([(94,5),(103,5),(105,28),(99,30),(94,22)],'#c77070')
r((55,4,105,5),'#69554c')
# cozy bed
r((9,45,52,83),'#6e4d48'); r((12,49,49,79),'#f9e3b1')
r((13,50,48,59),'#fff1cb'); r((15,52,46,57),'#e9d9b7')
r((12,61,49,78),'#779f91');r((12,63,49,65),'#a5c5a4')
for x in (16,26,36,46): r((x,68,x+1,77),'#5f837b')
r((7,78,54,84),'#8b5d4d','#6e4d48'); r((9,85,12,88),'#6e4d48');r((49,85,52,88),'#6e4d48')
# shelf and books
r((119,33,150,58),'#71564b');r((122,36,147,54),'#ddb389')
for x,col,h in [(124,'#d3756b',11),(130,'#e8c970',15),(136,'#729a92',12),(142,'#9f7991',17)]: r((x,54-h,x+3,53),col)
r((117,56,152,61),'#6e4d48')
# plant
r((135,21,145,34),'#b97956','#6e4d48');r((136,21,144,23),'#edd29c')
p([(139,21),(131,16),(128,8),(136,10),(140,16),(144,7),(151,9),(147,17),(142,21)],'#568575')
# rug, inset checker motif
d.ellipse((44,76,119,119),fill='#855e71'); d.ellipse((47,79,116,116),fill='#d18180');d.ellipse((51,83,112,112),fill='#edac94')
for x in range(62,108,12): r((x,94,x+3,97),'#c87d7d')
# bowl
p([(116,102),(145,102),(141,112),(120,112)],'#496b6f');r((118,103,143,106),'#a9d4c1');r((121,100,140,103),'#f2d18a')
# toy box
r((119,66,151,82),'#ad7555','#6e4d48');r((122,69,148,79),'#e3b278');r((132,72,138,74),'#6e4d48')
d.ellipse((121,61,131,70),fill='#c87176',outline='#6e4d48');r((137,60,145,68),'#83afb0','#486c6a')
im.save(P/'room.png')
# Bumble: rounded cream bunny placeholder, expressive 24x26 sprites.
def sprite(name,mode):
    a=Image.new('RGBA',(24,26),(0,0,0,0)); g=ImageDraw.Draw(a)
    def rr(xy,c):g.rectangle(xy,fill=c)
    def pp(xy,c):g.polygon(xy,fill=c)
    ink='#354952'; fur='#e8c982'; light='#fae8b4'; shade='#c79b65'; pink='#d98585'
    if mode=='sleep':
        pp([(2,18),(4,14),(9,12),(16,12),(21,16),(22,21),(19,24),(4,24),(1,21)],ink)
        pp([(3,18),(5,15),(10,13),(16,13),(20,17),(21,21),(18,23),(5,23),(2,21)],fur)
        rr((7,15,13,16),light);rr((16,18,19,18),ink);rr((5,21,10,22),shade)
    else:
        pp([(5,12),(4,3),(6,1),(9,1),(10,4),(11,10),(13,10),(14,3),(16,0),(19,1),(20,4),(19,12),(22,15),(23,20),(20,24),(4,24),(1,21),(1,17)],ink)
        pp([(6,12),(5,4),(7,2),(8,2),(9,5),(10,12),(14,12),(15,4),(17,2),(18,2),(19,4),(18,12),(21,15),(22,20),(19,23),(5,23),(2,20),(2,17)],fur)
        rr((7,4,8,9),pink);rr((16,4,17,9),pink)
        rr((5,15,18,21),light);rr((3,20,6,22),shade);rr((17,20,20,22),shade)
        if mode=='back':
            rr((5,15,18,21),fur);rr((9,18,14,22),light);rr((18,14,19,16),ink)
        elif mode=='side':
            rr((7,15,9,15),ink);rr((15,15,18,15),ink);rr((17,16,18,17),ink);rr((12,19,14,19),ink)
        elif mode=='blink':
            rr((6,16,9,16),ink);rr((15,16,18,16),ink);rr((11,19,12,19),pink)
        elif mode=='eat':
            rr((6,15,8,17),ink);rr((15,15,17,17),ink);rr((11,19,13,21),ink);rr((9,22,14,23),'#d48656')
        else:
            rr((6,15,8,17),ink);rr((15,15,17,17),ink);rr((11,19,12,19),pink)
            if mode=='happy':rr((10,20,13,21),ink);rr((4,18,5,18),pink);rr((19,18,20,18),pink)
    a.save(P/(name+'.png'))
for mode in ('idle','blink','happy','side','back','eat','sleep'):sprite('bumble_'+mode,mode)
# Pixel hearts avoid relying on platform font glyph coverage.
for filled in (True,False):
    a=Image.new('RGBA',(13,12),(0,0,0,0));g=ImageDraw.Draw(a)
    g.polygon([(0,2),(2,0),(4,0),(6,2),(8,0),(10,0),(12,2),(12,5),(6,11),(0,5)],fill='#904e5a')
    g.polygon([(1,2),(2,1),(4,1),(6,3),(8,1),(10,1),(11,2),(11,5),(6,9),(1,5)],fill='#d87583' if filled else '#f2e9cf')
    if filled:g.rectangle((2,2,3,3),fill='#f4b7a8')
    a.save(P/('heart_full.png' if filled else 'heart_empty.png'))

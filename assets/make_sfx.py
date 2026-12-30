"""Original short chiptune effects, not songs. Standard-library WAV generator."""
import math, struct, wave
from pathlib import Path
from PIL import Image,ImageDraw
P=Path(__file__).parent
RATE=22050
# (frequency, duration): short, gentle original arcade motifs.
sounds={
'feed':[(350,.055),(480,.06),(600,.07)],
'clean':[(680,.055),(960,.075)],
'rest':[(440,.10),(330,.13)],
'play':[(500,.065),(680,.075)],
'bond':[(440,.07),(554,.07),(659,.10)],
'hatch':[(320,.065),(480,.065),(640,.09),(800,.12)],
'growth':[(392,.075),(523,.075),(659,.09),(784,.12)],
'point':[(880,.048)],
'finish':[(520,.075),(620,.11)],
'best':[(523,.065),(659,.065),(784,.065),(1047,.15)],
'retire':[(659,.08),(523,.08),(392,.13)],
'toggle':[(620,.07)]
}
for name,notes in sounds.items():
 samples=[]
 for freq,duration in notes:
  n=int(RATE*duration)
  for i in range(n):
   t=i/RATE
   env=min(1,t/.006)*min(1,(n-i)/RATE/.022)
   # Soft square-wave approximation: triangle harmonics, no sharp clicks.
   s=sum(math.sin(2*math.pi*freq*t*k)*a for k,a in [(1,1),(3,.15),(5,.045)])
   samples.append(int(5700*env*s))
  samples.extend([0]*int(RATE*.012))
 with wave.open(str(P/'sfx'/f'{name}.wav'),'wb') as w:
  w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE)
  w.writeframes(struct.pack('<'+'h'*len(samples),*samples))
# Original launcher icon: warm Bumble against a teal egg-shaped backdrop.
im=Image.new('RGBA',(64,64),'#243b40')
d=ImageDraw.Draw(im)
d.rounded_rectangle((3,3,60,60),radius=12,fill='#88b5a0',outline='#e9dfc3',width=2)
d.ellipse((9,9,54,54),fill='#f5e8c5',outline='#54786e',width=2)
sprite=Image.open(P/'buddies'/'bumble_0_adult_idle.png').convert('RGBA')
im.alpha_composite(sprite,(16,15))
d.rectangle((47,12,49,17),fill='#fff1ce');d.rectangle((45,14,51,15),fill='#fff1ce')
im.resize((512,512),Image.Resampling.NEAREST).save(P/'icon.png')
# Adaptive launcher layers. Keep the key creature inside the 264px safe area.
Image.new('RGB',(432,432),'#88b5a0').save(P/'icon_adaptive_bg.png')
fg=Image.new('RGBA',(432,432),(0,0,0,0)); fd=ImageDraw.Draw(fg)
fd.ellipse((104,104,328,328),fill='#f5e8c5',outline='#54786e',width=7)
fg.alpha_composite(sprite.resize((192,192),Image.Resampling.NEAREST),(120,120))
fg.save(P/'icon_adaptive_fg.png')

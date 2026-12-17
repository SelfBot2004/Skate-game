"""Deterministic original albedo; no external assets, fonts, or network."""
from pathlib import Path
import random
from PIL import Image, ImageDraw, ImageFilter
root=Path(__file__).resolve().parent.parent
rng=random.Random(9249)
w,h=1024,384
im=Image.new("RGB",(w,h),(139,128,109))
d=ImageDraw.Draw(im)
for j,y in enumerate(range(0,h,13)):
    for x in range(-(j%2)*23,w,46):
        shade=rng.randrange(-14,15)
        color=tuple(k+shade for k in (140,113,91))
        d.rectangle((x+1,y+1,x+44,y+11),fill=color)
for y in range(315,h,8):
    d.line((0,y,w,y),fill=(110,105,93),width=1)
d.rectangle((0,321,w,362),fill=(92,104,99))
d.rectangle((0,320,w,323),fill=(159,164,145))
d.rectangle((0,19,w,29),fill=(110,103,87))
d.rectangle((0,91,w,98),fill=(125,118,98))
d.rectangle((0,104,w,106),fill=(170,151,117))
for x in [102,247,392,632,777,922]:
    d.rectangle((x-55,101,x+55,220),fill=(151,125,98))
    d.rectangle((x-48,112,x+48,207),fill=(49,61,60))
    d.rectangle((x-45,116,x+45,202),fill=(82,111,111))
    for yy in range(117,203):
        shift=int((202-yy)*.40)
        d.line((x-44,yy,x+44,yy), fill=(68+shift,89+shift,91+shift),width=1)
    d.line((x,117,x,202),fill=(44,61,62),width=5)
    d.line((x-44,159,x+44,159),fill=(44,61,62),width=5)
    d.line((x-54,212,x+54,212),fill=(170,144,108),width=7)
    d.line((x-52,216,x+52,216),fill=(114,101,84),width=4)
for x in [102,247,392,632,777,922]:
    d.rectangle((x-30,256,x+30,293),fill=(74,85,79))
    for y in range(260,292,5):
        d.line((x-26,y,x+26,y),fill=(125,137,122),width=2)
# Twin recessed service doors, ~1.4m wide x 2.1m high at world scale.
d.rectangle((466,193,559,383),fill=(169,137,98))
d.rectangle((474,205,551,383),fill=(56,72,70))
d.rectangle((479,213,546,383),fill=(71,92,89))
d.line((512,215,512,382),fill=(44,61,63),width=4)
d.rectangle((501,301,508,305),fill=(202,173,103))
d.rectangle((517,301,524,305),fill=(202,173,103))
d.rectangle((484,229,505,253),fill=(99,132,134))
d.rectangle((519,229,540,253),fill=(99,132,134))
d.rectangle((476,169,548,185),fill=(58,70,68))
for x in range(483,544,12):
    d.line((x,172,x+7,181),fill=(196,163,95),width=3)
# Small stains baked into the wall rather than overlaid decals.
wash=Image.new('L',(w,h))
a=ImageDraw.Draw(wash)
for i in range(44):
    x=rng.randrange(w); y=rng.randrange(h); length=rng.randrange(10,34)
    a.ellipse((x,y,x+rng.randrange(2,5),y+length),fill=rng.randrange(14,47))
wash=wash.filter(ImageFilter.GaussianBlur(4))
im=Image.composite(Image.new('RGB',(w,h),(57,66,57)),im,wash)
im.save(root/'art/weir/control_wall.png',optimize=True)

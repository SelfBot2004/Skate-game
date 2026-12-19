"""Labels reference world positions on the exact export, not drawn links."""
import sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
o=Path(sys.argv[1]); s=Image.new("RGB",(1560,1730),"#19292d"); d=ImageDraw.Draw(s)
def font(sz,b=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",sz)
def tx(x,y,t,z=24,b=False,c="#f4f5ea"): d.text((x,y),t,font=font(z,b),fill=c)
def img(name,y):
    im=Image.open(o/(name+".png")).convert("RGBA");s.paste(im,(30,y),im)
def plan_tag(x,z,dx,dy,word):
    px=round(780+(x+29)*10); py=round(503+(z-141)*10)
    xx,yy=px+dx,py+dy
    w=round(d.textlength(word,font=font(24,True)))+24
    d.line([(px,py),(xx+w//2,yy+19)],fill="#e9f5f1",width=3)
    d.ellipse((px-5,py-5,px+5,py+5),fill="#9ae2d1")
    d.rounded_rectangle((xx,yy,xx+w,yy+39),radius=7,fill="#1e3438")
    tx(xx+12,yy+5,word,24,True)
tx(29,17,"BREAKWATER DOCKS / EAST INFRASTRUCTURE / CLOSED REVIEW",24,True,"#99e0d3")
tx(27,54,"Eastern N02 road section",49,True)
tx(30,122,"Actual Godot meshes. Offline lighting is representative; runtime surface paint and materials are not reproduced.",22)
img("n02-east-plan",168)
plan_tag(-56.73,133.05,-216,-140,"P75 staff court")
plan_tag(-59.8,146.5,-238,94,"Earlier junction still unbuilt")
plan_tag(-25.3,143.3,-83,-174,"Gap held")
plan_tag(10.0,141.25,-65,95,"57 m new closed section")
img("n02-east-detail",862)
d.rounded_rectangle((48,885,537,932),radius=7,fill="#1e3438")
tx(62,894,"WEST END AND FOOTWAY DETAIL",24,True)
tx(31,1683,"Not an in-game screenshot. No through road, crossings or rider access have been opened.",23,True,"#99e0d3")
s.save(o/"Breakwater-Eastern-N02-Offline-Review.png")

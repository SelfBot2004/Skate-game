"""Label actual geometry without overlaying inferred road or footway links."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

o=Path(sys.argv[1])
page=Image.new("RGB",(1500,1925),"#1d2a2d")
dr=ImageDraw.Draw(page)
def font(n,b=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",n)
def t(x,y,s,n=22,b=False,c="#f2f2e7"):
    dr.text((x,y),s,font=font(n,b),fill=c)
def image(f, y):
    im=Image.open(o/(f+".png")).convert("RGBA")
    page.paste(im,(30,y),im)
def tag(pos,move,word):
    x,z=pos
    px=round(750+(x+59.5)*1440/74)
    py=round(584+(z-142)*1440/74)
    lx,ly=px+move[0],py+move[1]
    w=int(dr.textlength(word,font=font(23,True)))+27
    dr.line([(px,py),(lx+int(w*.5),ly+18)],fill="#e2f4ee",width=3)
    dr.ellipse((px-5,py-5,px+5,py+5),fill="#81d9c9")
    dr.rounded_rectangle((lx,ly,lx+w,ly+37),radius=8,fill="#1e3337")
    t(lx+13,ly+4,word,23,True)
t(28,19,"BREAKWATER DOCKS / N02 AND P75 / CLOSED REVIEW",23,True,"#94dece")
t(25,54,"Staff court and separate road sections",46,True)
t(30,117,"Actual Godot meshes. Offline materials and lighting are representative; no traffic access implied.",23)
image("p75_top",164)
tag((-79.68,146.79),(-115,140),"N02 west section")
tag((-39.76,144.38),(-30,155),"N02 east section")
tag((-56.75,127.55),(-100,-100),"2 m protected rear strip")
tag((-58.20,131.25),(-255,8),"P75 staff court")
tag((-56.24,139.13),(62,-63),"Driveway held")
tag((-60.1,146.45),(-96,96),"No junction built")
image("p75_court",1025)
dr.rounded_rectangle((53,1046,288,1094),radius=6,fill="#1e3337")
t(65,1055,"COURT CLOSE-UP",24,True)
t(30,1878,"Not an in-game screenshot. No through road, crossings, parking operation or rider access has opened.",22,True,"#94dece")
page.save(o/"Breakwater-N02-P75-Offline-Review.png")

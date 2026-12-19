"""Annotate measured native road and clearly reserved but unbuilt connections."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

o=Path(sys.argv[1])
page=Image.new("RGB",(1540,2745),"#192b2f")
d=ImageDraw.Draw(page)
def font(z,b=False):return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",z)
def tx(x,y,s,z=23,b=False,c="#f3f5e9"):d.text((x,y),s,font=font(z,b),fill=c)
def paste(name,y):
    im=Image.open(o/(name+".png")).convert("RGBA")
    page.paste(im,(30,y),im)
def tag(x,z,dx,dy,word):
    px=round(770+(x+70)*1480/172); py=round(1013+(z-232)*1480/172)
    a,b=px+dx,py+dy
    w=round(d.textlength(word,font=font(25,True)))+24
    d.line([(px,py),(a+w/2,b+18)],fill="#ebf8f1",width=3)
    d.ellipse((px-5,py-5,px+5,py+5),fill="#a0e5d3")
    d.rounded_rectangle((a,b,a+w,b+41),radius=8,fill="#1f373b")
    tx(a+12,b+5,word,25,True)
tx(30,20,"BREAKWATER DOCKS / BASIN SERVICE CRESCENT / CLOSED CONSTRUCTION REVIEW",24,True,"#95e2d2")
tx(29,56,"N04 and the retained perimeter gap",46,True)
tx(32,122,"Actual Godot meshes. Offline lighting and finishes are representative, with shader paint and labels omitted.",22)
paste("n04-plan",173)
tag(-60,146,140,-48,"J05 remains held")
tag(-67.84,165.98,83,-23,"1  /  9 m")
tag(-72.85,194,98,-25,"2  /  30 m")
tag(-73.26,236.79,94,-37,"3  /  34 m")
tag(-68.39,296.19,115,-20,"4  /  26 m")
tag(-113.5,234,-331,-85,"Y04 hardstand: gate held")
tag(-52,220,109,-67,"Y05 reservation, no link")
tag(-70,323,-273,-60,"J08 to N03: still held")
tag(-114,329,-167,-50,"Previously built N03")
paste("n04-basin-context",1874)
d.rounded_rectangle((55,1900,531,1949),radius=8,fill="#1f373b")
tx(69,1910,"WORKSHOP AND BASIN EDGE",25,True)
tx(30,2700,"Offline review, not a screenshot. Junctions, yard access, traffic and rider links remain closed.",22,True,"#95e2d2")
page.save(o/"Breakwater-N04-Offline-Review.png")

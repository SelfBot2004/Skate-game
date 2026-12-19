"""Compose measured route angles, not a native shader or gameplay capture."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json
import sys

out=Path(sys.argv[1])
cam=json.loads((out/"n02-cameras.json").read_text())[0]
anchors=json.loads((out/"n02-anchors.json").read_text())
sheet=Image.new("RGB",(1500,1772),"#18252d")
d=ImageDraw.Draw(sheet)
def font(px,b=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",px)
def t(at,s,px=21,c="#edf3f5",b=False):
    d.text(at,s,font=font(px,b),fill=c)
def panel(name):
    im=Image.open(out/f"{name}.png").convert("RGBA")
    return Image.alpha_composite(Image.new("RGBA",im.size,"#2a4150"),im).convert("RGB")

t((36,23),"Breakwater Docks / N02 road review",45,b=True)
t((36,87),"Offline illustration from generated Godot geometry • Representative materials, not gameplay",22,"#a8c5cb")
top=panel("n02-plan")
sheet.paste(top,(40,128))
def loc(p):
    x,_,z=p
    dx=(x-cam["eye"][0])*top.width/cam["width"]
    dy=(z-cam["eye"][2])*top.width/cam["width"]
    return (40+top.width/2+dx,128+top.height/2+dy)
def link(key, anchor, label, color):
    if key not in anchors:
        return
    x,y=loc(anchors[key])
    tx,ty=anchor
    width=d.textlength(label,font=font(20,True))
    d.line((x,y,tx,ty+12),fill=color,width=3)
    d.ellipse((x-5,y-5,x+5,y+5),fill=color,outline="#17242c",width=2)
    d.rounded_rectangle((tx-6,ty-4,tx+width+8,ty+28),4,fill="#18252d")
    t((tx,ty),label,20,color,True)
link("road",(130,264),"N02 · Closed carriageway","#abe7dc")
link("footway",(951,567),"N02 · Kerbs and footway","#abe7dc")
link("barrier",(149,806),"K3-16 stop · PC12 remains closed","#f1ce87")
bar=min(cam["width"]*.2,10.)*top.width/cam["width"]
d.rounded_rectangle((65,881,285,939),4,fill="#18252d")
d.line((82,919,82+bar,919),fill="#edf1f2",width=3)
for x in (82,82+bar): d.line((x,912,x,925),fill="#edf1f2",width=3)
t((79,892),f"0                  {round(min(cam['width']*.2,10.),1):g} m",17)
d.rounded_rectangle((1370,149,1434,230),4,fill="#18252d")
t((1393,151),"N",21,b=True)
d.line((1404,181,1404,217),fill="#edf1f2",width=3)
d.polygon(((1404,178),(1398,185),(1410,185)),fill="#edf1f2")
t((40,980),"Kerb and footway / oblique inspection",25,b=True)
t((40,1020),"Kerbs and footways follow the curve. Terminal guards and PC12/PC37 holds remain closed.",20,"#aac2c7")
sheet.paste(panel("n02-kerb"),(40,1060))
t((41,1729),"Illustrative shading only. No route, device or real-world road standards certification.",18,"#aac2c7")
sheet.save(out/"Breakwater-N02-Closed-Road-Offline-Review.png")

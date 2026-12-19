"""Offline whole district overview. Draw QA labels over actual exported meshes."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json
import sys

out=Path(sys.argv[1])
sheet=Image.new("RGB",(1560,1871),"#17242c")
d=ImageDraw.Draw(sheet)
def font(px,b=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",px)
def text(at,s,px=21,c="#f0f6f6",b=False):
    d.text(at,s,font=font(px,b),fill=c)
def pic(name):
    im=Image.open(out/f"{name}.png").convert("RGBA")
    return Image.alpha_composite(Image.new("RGBA",im.size,"#2c4350"),im).convert("RGB")
text((35,24),"Breakwater Docks / Whole district review",45,b=True)
text((35,86),"Offline review from generated Godot meshes • Representative materials and lighting, not gameplay",22,"#a8c3ca")
overview=pic("whole")
sheet.paste(overview,(35,130))

def loc(x,z):
    return 35+overview.width/2+(x+205)*overview.width/670,130+overview.height/2+(z-125)*overview.width/670

def note(x,z,anchor,s,color):
    tx,ty=anchor; sx,sy=loc(x,z)
    width=d.textlength(s,font=font(19,True))
    d.line((sx,sy,tx,ty+11),fill=color,width=3)
    d.ellipse((sx-6,sy-6,sx+6,sy+6),fill=color,outline="#17242c",width=2)
    d.rounded_rectangle((tx-6,ty-5,tx+width+8,ty+27),4,fill="#17242c")
    text((tx,ty),s,19,color,True)

green="#abe8df"
amber="#f2ce86"
note(-458,-9,(63,345),"LU02 locked dispatch",green)
note(-129,-41,(903,240),"E01 / W6 footway join",green)
note(-209,154.5,(547,756),"K3-16 bend held",amber)
note(-194,194,(947,830),"H03 bowl held",amber)
note(-463,193,(68,903),"H03D remains unbuilt",amber)
note(-109,229,(1012,1022),"Y04 workshop and locked approach",green)
note(-171,262,(631,1113),"H07 terrace held",amber)
d.rounded_rectangle((66,1164,363,1240),4,fill="#17242c")
d.line((88,1206,310,1206),fill="#edf1f2",width=3)
for x in (88,310): d.line((x,1200,x,1212),fill="#edf1f2",width=3)
text((86,1175),"0                              100 m",17)
d.rounded_rectangle((1434,159,1500,236),4,fill="#17242c")
text((1459,163),"N",19,b=True)
d.line((1467,194,1467,219),fill="#e8f2f4",width=3)
d.polygon(((1467,191),(1461,198),(1473,198)),fill="#e8f2f4")

for x,name,title in [(35,"bowl","H03 closed shell and guarded rim"),(800,"yard","Y04 staged yard and stock markings")]:
    text((x,1281),title,24,b=True)
    sheet.paste(pic(name),(x,1320))
text((35,1839),"Shared terrain assembly only. Viewed parts are not a verified through route; no traffic, riding or phone certification.",17,"#a8c3ca")
sheet.save(out/"Breakwater-Whole-District-Offline-Review.png")

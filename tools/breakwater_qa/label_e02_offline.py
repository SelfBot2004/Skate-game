"""Mark measured positions on the actual exported east freight roadway."""
import sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
o=Path(sys.argv[1]); page=Image.new("RGB",(1260,2120),"#192a2f"); d=ImageDraw.Draw(page)
def font(z,b=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans"+("-Bold" if b else "")+".ttf",z)
def tx(x,y,s,z=23,b=False,c="#f3f3e9"):
    d.text((x,y),s,font=font(z,b),fill=c)
def image(name,y):
    im=Image.open(o/(name+".png")).convert("RGBA")
    page.paste(im,(30,y),im)
def tag(x,z,dx,dy,word):
    px=round(630+(x-52)*1200/107); py=round(714+(z-59)*1200/107)
    a,b=px+dx,py+dy
    w=round(d.textlength(word,font=font(23,True)))+24
    d.line([(px,py),(a+w/2,b+18)], fill="#edf6f1", width=3)
    d.ellipse((px-5,py-5,px+5,py+5),fill="#99e7d8")
    d.rounded_rectangle((a,b,a+w,b+39),radius=7,fill="#1e3438")
    tx(a+12,b+5,word,23,True)
tx(30,18,"BREAKWATER DOCKS / E02 FREIGHT SPINE / CLOSED REVIEW",22,True,"#95ddcf")
tx(27,53,"Two surveyed E02 road sections",46,True)
tx(30,120,"Actual Godot meshes. Offline lighting and finishes are representative; shader paint is omitted.",21)
image("e02-plan",164)
tag(35.5,30.,-331,-66,"27 m closed section")
tag(40.7,53.,184,-29,"WST15 gap held")
tag(58.1,79.3,100,10,"49 m closed section")
image("e02-bend",1285)
d.rounded_rectangle((49,1309,473,1350),radius=7,fill="#1e3438")
tx(64,1315,"BENDS, KERBS AND FOOTWAYS",23,True)
tx(30,2090,"Not an in-game screenshot. No junction, crossing, traffic or rider access has opened.",22,True,"#95ddcf")
page.save(o/"Breakwater-E02-Offline-Review.png")
